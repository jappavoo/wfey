#include "include/gpu_source.h"
#include "include/gpu_src.cuh"
#include "include/wfey.h"
#include "include/logging.h"

#include <cuda/atomic>
#include <cuda_runtime.h>

#include <stdio.h>

//__device__ void buffer_write_gpu(int eventID, int srcID, int epID, uint64_t time, struct Log *buffer_log) {
__device__ int buffer_write_gpu(int eventID, int srcID, int epID, uint64_t time, struct Log *buffer_log) {
  int rt = 0;
  struct Log_Item item = {eventID = eventID, srcID = srcID, epID = epID,
                          time = time};
  int write_index = buffer_log->write_index;
  buffer_log->write_index = write_index + 1;
  
  if (write_index >= BUFFER_SIZE) {
    printf("Overflow of log buffer\n");
    rt = -1;
  }
  
  buffer_log->buffer[write_index] = item;
  

  return rt;
}

__device__ void gpu_doorbell_press(doorbell_t *db)
{
  atomicExch((unsigned long long *)db, (unsigned long long)DOORBELL_PRESSED);
}


__global__ void gpu_source_kernel(int num_srcs, struct Source *srcs) {
  int thread_id = blockIdx.x * blockDim.x + threadIdx.x;
  
  if (thread_id < num_srcs) {
    double nrem;
    source_t src = &srcs[thread_id];
    struct Log *src_log = src->log;
    double delay = (src->sleep) * 1000000000; // in nsec
    double delay_mod = (src->sleep_mod) * 1000000000; // in nsec
    
#ifdef USE_DOORBELL
    doorbell_t *db = &(src->mb->db.db);
#endif
    
    struct MailBox_Slot *mb_slot = &(src->mb->mb[(src->id)-1]); // src id's are 1-indexed

    // Add source random delay -- maybe even do that during init
    int eventnum = 0;
    uint64_t timestamp;
    double before_sleep, after_sleep, before_time, after_time;
    
    nrem = delay_mod;
    //before_time = GPU_CLOCK_GET;
    while (nrem > 0) {
      before_sleep = GPU_CLOCK_GET;
      __nanosleep(nrem);
      after_sleep = GPU_CLOCK_GET;
      nrem = nrem - (after_sleep-before_sleep);
    }
    //after_time = GPU_CLOCK_GET;
    //printf("thread %d: pre sleep time: %f\n", thread_id, after_time-before_time);
    
    do {      
      int atomic_ret = atomicCAS((int *)&src->event, 0, 1);

      if (atomic_ret == 1){
	continue;
      }else{
	if (eventnum != 0) { // end timestamp
	  timestamp = GPU_CLOCK_GET;
	  //BPRINT("GPU == %d %d %d %ld\n", mb_slot->event_num, mb_slot->id, src->ep_id, timestamp);
	  if (buffer_write_gpu(mb_slot->event_num, mb_slot->id, src->ep_id, timestamp, src_log) < 0) {
	    break;
	  }
	  after_time = GPU_CLOCK_GET;
	  nrem = delay - (after_time-before_time); // time to sleep before next event
	  while ( nrem > 0 ) { // maybe want to have special case for <1ms
	    before_sleep = GPU_CLOCK_GET;
	    __nanosleep(nrem); // max granularity of 1ms >:(
	    after_sleep = GPU_CLOCK_GET;
	    nrem = nrem - (after_sleep-before_sleep);
	  }
	} // end timestamp
	eventnum++;
	mb_slot->event_num = eventnum;
	
	timestamp = GPU_CLOCK_GET;
	if (buffer_write_gpu(mb_slot->event_num, mb_slot->id, src->ep_id, timestamp, src_log) < 0) {
	  break;
	}
      } // atomic check
      
#ifdef USE_DOORBELL
      gpu_doorbell_press(db);
#ifndef USE_MONITOR // To use the monitor the doorbell must be on
      SEV();
#endif
#endif
      before_time = GPU_CLOCK_GET;
    } while ( !src->end_flag );
  }
}

extern "C" void kernel_wrapper(int blocks, int threads, int num_srcs, struct Source *srcs) {

  int clk = 1;
  int device = 0;
  cudaError_t err;

  err = cudaGetDevice(&device);
		      
  err = cudaDeviceGetAttribute(&clk, cudaDevAttrClockRate, device);
  //printf("peak clock:%d\n", clk);
 
  gpu_source_kernel<<<blocks, threads>>>(num_srcs, srcs);
  cudaError_t rc = cudaGetLastError();
  CUDA_CHECK(rc);
}

extern "C" void gpu_source_synchronize(void)
{
  cudaError_t rc = cudaDeviceSynchronize();
  CUDA_CHECK(rc);
}

extern "C" void gpu_source_reset()
{
  cudaError_t rc = cudaDeviceReset();
  CUDA_CHECK(rc);
}

//todo diff btn two clocks
