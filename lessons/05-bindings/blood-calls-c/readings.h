/* A small C library for lists of sensor readings. It knows nothing about Blood. */
#ifndef READINGS_H
#define READINGS_H
#include <stddef.h>
#include <stdint.h>

typedef struct { int32_t low, high; double mean; } readings_summary;

/* Fills `out`. Returns 0, or -1 with errno set to EINVAL when there are no readings. */
int readings_summarize(const int32_t *values, size_t count, readings_summary *out);

/* Calls visit(index, value, context) for each reading above `limit`. */
typedef void (*readings_visit)(uint64_t index, int32_t value, void *context);
void readings_above(const int32_t *values, size_t count, int32_t limit, readings_visit visit, void *context);

#endif
