/* A C program that uses the Blood library. `blood build` writes words.h. */
#include <pthread.h>
#include <stdio.h>
#include <string.h>
#include "words.h"

#define TEXT(s) (const uint8_t *)(s), strlen(s)

static void *count_on_thread(void *result) {
    *(uint64_t *)result = words_count(TEXT("one two three"));
    return NULL;
}

int main(void) {
    const char *text = "a compiled language with effects";
    printf("words: %llu\n", (unsigned long long)words_count(TEXT(text)));

    char longest[32] = {0};
    uint64_t length = words_longest(TEXT(text), (uint8_t *)longest, sizeof longest - 1);
    printf("longest: %s (%llu)\n", longest, (unsigned long long)length);

    /* A trap ends the call and not the program, so C has to ask whether there was one. */
    uint64_t average = words_average_length(TEXT(""));
    printf("average of nothing: %llu, trap code %s\n", (unsigned long long)average,
           blood_last_trap_code() != 0 ? "set" : "not set");
    printf("reason: %s\n", blood_last_trap_msg());

    /* Several threads can be in the library at once. */
    pthread_t threads[4];
    uint64_t counts[4] = {0}, sum = 0;
    for (int i = 0; i < 4; i++) {
        if (pthread_create(&threads[i], NULL, count_on_thread, &counts[i]) != 0) return 1;
    }
    for (int i = 0; i < 4; i++) {
        pthread_join(threads[i], NULL);
        sum += counts[i];
    }
    printf("words on 4 threads: %llu\n", (unsigned long long)sum);
    return 0;
}
