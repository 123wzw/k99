/*
 * HAL: OLED Display Driver
 * Bridge between Idris2 FFI and Adafruit SSD1306 OLED
 * SPI Interface for Arduino Due
 */

#ifndef IDRIS_HAL_OLED_H
#define IDRIS_HAL_OLED_H

#include <stdint.h>
#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

/* Initialize OLED display */
void hal_oled_init(void);

/* Clear the display buffer */
void hal_oled_clear(void);

/* Update the display from buffer */
void hal_oled_display(void);

/* Draw a single pixel */
void hal_oled_draw_pixel(int x, int y, int color);

/* Draw a filled rectangle */
void hal_oled_fill_rect(int x, int y, int w, int h, int color);

/* Draw text (5x7 font) */
void hal_oled_draw_text(int x, int y, const char* text);

/* Draw a bitmap */
void hal_oled_draw_bitmap(int x, int y, const uint8_t* bitmap,
                          int w, int h, int color);

#ifdef __cplusplus
}
#endif

#endif /* IDRIS_HAL_OLED_H */
