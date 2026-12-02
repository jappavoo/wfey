#ifndef __GPU_SOURCE_CUH__
#define __GPU_SOURCE_CUH__

#define SM_SYNC

#ifdef SM_SYNC
#define GPU_CLOCK_GET gpu_clock_ns()
#else
#define GPU_CLOCK_GET gpu_clock64()
#endif

__device__ void *gpu_producer(void *arg);
//__device__ void buffer_write_gpu(int eventID, int srcID, int epID, uint64_t time, struct Log *buffer_log);
__device__ int buffer_write_gpu(int eventID, int srcID, int epID, uint64_t time, struct Log *buffer_log);


__device__ static inline uint64_t gpu_clock_ns(void)
{
  uint64_t now = 0;
  asm volatile("mov.u64 %0, %%globaltimer;" : "=l"(now));
  return now;
}

__device__ static inline uint64_t gpu_clock64(void)
{
  uint64_t now = 0;
  asm volatile("mov.u64 %0, %%clock64;" : "=l"(now));
  return now;
}

__device__ int gpu_get_lock(int *lock) {
  while ( atomicCAS(lock, 0, 1) == 1 ) { }; // still locked
  return 1;
}
__device__ int gpu_release_lock(int *lock) {
  // maybe dont want loop here but just unlock
  while ( atomicCAS(lock, 1, 0) == 0 ) { }; // you don't have lock??
  return 0;
}

#endif
