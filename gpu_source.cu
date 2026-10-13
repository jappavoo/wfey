#include "include/gpu_source.h"
#include "include/wfey.h"
//#include "include/logging.h"

#include <cuda/atomic>
#include <cuda_runtime.h>

#include <stdio.h>


__device__ static inline uint64_t gpu_clock_ns(void)
{
  uint64_t now;
  asm volatile("mov.u64 %0, %%globaltimer;" : "=l"(now));
  return now;
}

__device__ void gpu_doorbell_press(doorbell_t *db)
{
  atomicExch((unsigned long long *)db, (unsigned long long)DOORBELL_PRESSED);
}

/*
  __global__ void gpu_source_kernel(uint64_t *doorbell, int *event_state,
  uint64_t events, uint64_t interval_ns)
  {
  // comment block below to test on GPU power
  // nvidia-smi -q -d POWER -l 1 command for seeing instantaneous power usage
  cuda::atomic_ref<uint64_t, cuda::thread_scope_system> bell(*doorbell);
  cuda::atomic_ref<int, cuda::thread_scope_system> state(*event_state);
  uint64_t next = gpu_clock_ns();

  for (uint64_t i = 0; i < events; i++) {
  while (gpu_clock_ns() < next) {
  }

  state.store(1, cuda::memory_order_release);
  bell.store(1, cuda::memory_order_release);
  next += interval_ns;
  }
  }
*/

__global__ void gpu_source_kernel(int num_srcs, struct Source *srcs) {
  int thread_id = blockIdx.x * blockDim.x + threadIdx.x;
  if (thread_id < num_srcs) {
  
    source_t src = &srcs[thread_id];
    
    double delay = (src->sleep) * 1000; // in ms
    //int src_id = src->id;
    
#ifdef USE_DOORBELL
    doorbell_t *db = &(src->mb->db.db);
#endif
    
    struct MailBox_Slot *mb_slot = &(src->mb->mb[(src->id)-1]); // src id's are 1-indexed

    // Add source random delay -- maybe even do that during init
  
    int eventnum = 1;
    uint64_t timestamp;

    //__syncthreads();
    while ( !src->end_flag ) {
      for (int i = 0; i < 1000000; i++) {
	__nanosleep(delay); // max granularity of 1ms >:(
      }

      mb_slot->event_num = eventnum;
      int atomic_ret = atomicCAS((int *)&src->event, 0, 1);
      if (atomic_ret == 1){
	continue;
      }else{
	timestamp = gpu_clock_ns();
	//buffer_write_gpu(mb_slot->event_num, mb_slot->id, src->ep_id, timestamp);
	//printf("GPU == %d %d %d %ld\n", mb_slot->event_num, mb_slot->id, src->ep_id, timestamp);
	BPRINT("GPU == %d %d %d %ld\n", mb_slot->event_num, mb_slot->id, src->ep_id, timestamp);
	eventnum++;
      }
#ifdef USE_DOORBELL
      gpu_doorbell_press(db);
#ifndef USE_MONITOR // To use the monitor the doorbell must be on
      SEV();
#endif
#endif
    }
  }
}

extern "C" void kernel_wrapper(int blocks, int threads, int num_srcs, struct Source *srcs) {
  gpu_source_kernel<<<blocks, threads>>>(num_srcs, srcs);
  cudaError_t rc = cudaGetLastError();
  CUDA_CHECK(rc);
}

extern "C" void gpu_source_synchronize(void)
{
  cudaError_t rc = cudaDeviceSynchronize();
  CUDA_CHECK(rc);
}

extern "C" void gpu_source_reset(void)
{
  cudaError_t rc = cudaDeviceReset();
  CUDA_CHECK(rc);
}

