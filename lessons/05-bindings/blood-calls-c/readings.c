#include "readings.h"
#include <errno.h>

int readings_summarize(const int32_t *values, size_t count, readings_summary *out) {
    if (count == 0) {
        errno = EINVAL;
        return -1;
    }
    int64_t total = 0;
    out->low = out->high = values[0];
    for (size_t i = 0; i < count; i++) {
        if (values[i] < out->low) out->low = values[i];
        if (values[i] > out->high) out->high = values[i];
        total += values[i];
    }
    out->mean = (double)total / (double)count;
    return 0;
}

void readings_above(const int32_t *values, size_t count, int32_t limit, readings_visit visit, void *context) {
    for (size_t i = 0; i < count; i++) {
        if (values[i] > limit) visit(i, values[i], context);
    }
}
