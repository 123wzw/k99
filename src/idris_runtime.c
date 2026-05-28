/*
 * Minimal Idris2 Runtime for Arduino
 * Provides essential support functions for Idris2 C backend
 */

#include "idris_runtime.h"
#include <Arduino.h>

/* Simple bump allocator for embedded use */
#define HEAP_SIZE 8192
static uint8_t idris_heap[HEAP_SIZE];
static size_t heap_ptr = 0;

void* idris_malloc(size_t size) {
    if (heap_ptr + size > HEAP_SIZE) {
        /* Out of memory - try to reset */
        heap_ptr = 0;
        if (size > HEAP_SIZE) {
            idris_error("Allocation too large");
            return NULL;
        }
    }
    void* ptr = &idris_heap[heap_ptr];
    heap_ptr += (size + 3) & ~3; /* Align to 4 bytes */
    return ptr;
}

void* idris_realloc(void* ptr, size_t size) {
    /* Simplified: just allocate new memory */
    return idris_malloc(size);
}

void idris_free(void* ptr) {
    /* No-op for bump allocator */
    (void)ptr;
}

void idris_gc(void) {
    /* Simple GC: reset heap pointer
     * Note: This is only safe if no live pointers exist!
     * For a game loop, this can be called between frames.
     */
    heap_ptr = 0;
}

VALUE idris_mkString(const char* s) {
    VALUE v;
    v.tag = TAG_STR;
    size_t len = strlen(s);
    char* copy = (char*)idris_malloc(len + 1);
    strcpy(copy, s);
    v.info.p = copy;
    return v;
}

const char* idris_getString(VALUE v) {
    if (v.tag == TAG_STR) {
        return (const char*)v.info.p;
    }
    return "";
}

VALUE idris_mkInt(int64_t i) {
    VALUE v;
    v.tag = TAG_INT;
    v.info.i = i;
    return v;
}

int64_t idris_getInt(VALUE v) {
    if (v.tag == TAG_INT) {
        return v.info.i;
    }
    return 0;
}

void idris_error(const char* msg) {
    /* Blink SOS pattern on LED */
    pinMode(13, OUTPUT);
    while (1) {
        /* S: 3 short */
        for (int i = 0; i < 3; i++) {
            digitalWrite(13, HIGH);
            delay(150);
            digitalWrite(13, LOW);
            delay(150);
        }
        delay(200);
        /* O: 3 long */
        for (int i = 0; i < 3; i++) {
            digitalWrite(13, HIGH);
            delay(500);
            digitalWrite(13, LOW);
            delay(500);
        }
        delay(200);
        /* S: 3 short */
        for (int i = 0; i < 3; i++) {
            digitalWrite(13, HIGH);
            delay(150);
            digitalWrite(13, LOW);
            delay(150);
        }
        delay(1000);
    }
}

void idris_init(void) {
    heap_ptr = 0;
    memset(idris_heap, 0, HEAP_SIZE);
}
