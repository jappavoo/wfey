 O:=0
CFLAGS += -g -O${O} -std=gnu99 -MD -MP -Wall -Werror
NVCCFLAGS += -G -g -O${O} --diag-suppress=20094 --std=c++17
clinesize=$(shell cat /sys/devices/system/cpu/cpu0/cache/*/coherency_line_size | head -1)
CFLAGS += -D COHERENCY_LINE_SIZE=${clinesize}
LIBRARIES = -lpthread -lm
INCLUDES = include


TARGETS = busypoll_nodb busypoll_db wfe_nodb wfe_db_nomon wfe_db_mon wfe_db_mon_gpu_src hwmon_test
.PHONY: clean

all: ${TARGETS}
###
busypoll_nodb: busypoll_nodb.o wfey_hwmon.o
	${CC} ${CFLAGS} -o $@ $^ ${LIBRARIES}
busypoll_nodb.o: wfey.c
	${CC} ${CFLAGS} -c -DBUSY_POLL -o $@ wfey.c 

###
busypoll_db: busypoll_db.o wfey_hwmon.o
	${CC} ${CFLAGS} -o $@ $^ ${LIBRARIES}
busypoll_db.o: wfey.c
	${CC} ${CFLAGS} -c -DUSE_DOORBELL -DBUSY_POLL -o $@ wfey.c 

### use wfe but no doorbell to help filter suprious
wfe_nodb: wfe_nodb.o wfey_hwmon.o
	${CC} ${CFLAGS} -o $@ $^ ${LIBRARIES}
wfe_nodb.o: wfey.c
	${CC} ${CFLAGS} -c -o $@ wfey.c

### use wfe with doorbells but no monitor 
wfe_db_nomon: wfe_db_nomon.o wfey_hwmon.o
	${CC} ${CFLAGS} -o $@ $^ ${LIBRARIES}
wfe_db_nomon.o: wfey.c
	${CC} ${CFLAGS} -c -DUSE_DOORBELL -o $@ wfey.c

### use wfe with doorbells and monitors
wfe_db_mon: wfe_db_mon.o wfey_hwmon.o
	${CC} ${CFLAGS} -o $@ $^ ${LIBRARIES}
wfe_db_mon.o: wfey.c
	${CC} ${CFLAGS} -c -DUSE_DOORBELL -DUSE_MONITOR -o $@ wfey.c 

### uses wfe with doorbells and monitors with gpu sources
wfe_db_mon_gpu_src: wfe_db_mon_gpu_src.o wfey_hwmon.o gpu_source_db_mon.o
	nvcc ${NVCCFLAGS} -o $@ $^ ${LIBRARIES}
wfe_db_mon_gpu_src.o: wfey.c include/gpu_source.h
	${CC} ${CFLAGS} -c -DUSE_DOORBELL -DUSE_MONITOR -DGPU_SOURCE -o $@ $<
gpu_source_db_mon.o: gpu_source.cu include/gpu_source.h
	nvcc ${NVCCFLAGS} -c -DUSE_DOORBELL -DUSE_MONITOR -DGPU_SOURCE -o $@ $<


# gpu_logging.o: logging.c ${INCLUDES}/logging.h
# 	nvcc -x cu ${NVCFLAGS} -DGPU_SOURCE -c $<
logging.o: logging.c ${INCLUDES}/logging.h
	${CC} ${CFLAGS} -c $^
wfey_hwmon.o: wfey_hwmon.c ${INCLUDES}/wfey_hwmon.h
	${CC} ${CFLAGS} -c $^ 


hwmon_test: wfey_hwmon.c ${INCLUDES}/wfey_hwmon.h
	${CC} -D __STAND_ALONE__ ${CFLAGS} -o $@ $^

clean:
	rm -f $(wildcard *~ *.o *.d *.h.gch *.out ${TARGETS})
