#ifndef __GPU_SOURCE_H__
#define __GPU_SOURCE_H__

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

  // uncomment for general debug print statments
  //#define DEBUG
  
  // uncomment for error checking
#define ERROR

  // ripped from a proper error checking in cuda article 
#ifdef ERROR
#define CUDA_CHECK(call) do {					\
    cudaError_t err = call;					\
    if (err != cudaSuccess) {					\
      fprintf(stderr, "CUDA error in %s at %d: %s ",		\
	      __FILE__, __LINE__, cudaGetErrorString(err));	\
      exit(err);						\
    }								\
  } while (0)
#else
#define CUDA_CHECK(...)
#endif
  
  
  // uncomment to see debug prints from first thread in everny block
#define BDEBUG
  
#ifdef BDEBUG
#define BPRINT(fmt, ...) if (threadIdx.x == 0) {			\
    printf("(%d,%d,%d).(%d,%d,%d): %s: " fmt,				\
	   blockIdx.x, blockIdx.y, blockIdx.z,				\
	   threadIdx.x, threadIdx.y, threadIdx.z, __func__, __VA_ARGS__); \
  }
#else
#define BPRINT(...)
#endif

  
  void kernel_wrapper(int blocks, int threads, int num_srcs, struct Source *srcs);
  void gpu_source_synchronize(void);
  void gpu_source_reset(void);
  
#ifdef __cplusplus
}
#endif

#endif
