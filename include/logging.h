#ifndef __LOGGING_H__
#define __LOGGING_H__

#include <stdlib.h>
#include <pthread.h>
#include <stdio.h>
#include <stdint.h>

#define BUFFER_SIZE 128

struct Log_Item {
  int eventID;
  int srcID;
  int epID;
  uint64_t time;
};

struct Log {
  struct Log_Item *buffer;
  int write_index;
};

struct Log_Entry {
  struct Log *log;
  struct Log_Item item;
};

void *producer(void *arg);
void *consumer(void *arg);


static inline void buffer_write(int eventID, int srcID, int epID, struct timespec ts, struct Log *buffer_log) {
  uint64_t time = (ts.tv_sec*(1000000000)) + ts.tv_nsec;
  struct Log_Item item = {eventID = eventID, srcID = srcID, epID = epID,
			  time = time};
  int write_index = buffer_log->write_index;
  buffer_log->write_index = write_index + 1;
  
  if (write_index >= BUFFER_SIZE) {
    printf("Overflow of log buffer\n");
    exit(EXIT_FAILURE);
  }
  buffer_log->buffer[write_index] = item;
}

static inline void write_to_log(FILE *log, struct Log_Item data) {
  fprintf(log, "%d %d %d %ld\n", data.eventID, data.srcID, data.epID, data.time);
}

#endif
