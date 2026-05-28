/*
 * HAL OLED Implementation
 * Uses Adafruit SSD1306 library over SPI
 */

#include "idris_hal_oled.h"
#include <Adafruit_GFX.h>
#include <Adafruit_SSD1306.h>

/* OLED pins for Arduino Due (SPI)
 * CLK  -> SCK (Digital 76 / ICSP SCK)
 * MOSI -> MOSI (Digital 75 / ICSP MOSI)
 * CS   -> Digital 52
 * DC   -> Digital 9
 * RST  -> Digital 8
 */
#define OLED_CS   52
#define OLED_DC   9
#define OLED_RST  8

#define SCREEN_WIDTH  128
#define SCREEN_HEIGHT 64

/* Global OLED instance */
static Adafruit_SSD1306 display(SCREEN_WIDTH, SCREEN_HEIGHT,
                                 &SPI, OLED_DC, OLED_RST, OLED_CS);

void hal_oled_init(void) {
    /* Initialize SPI */
    SPI.begin();

    /* Initialize OLED with SPI clock */
    if (!display.begin(SSD1306_SWITCHCAPVCC, 0, false, false)) {
        /* Initialization failed - blink LED if possible */
        pinMode(13, OUTPUT);
        while (1) {
            digitalWrite(13, HIGH);
            delay(250);
            digitalWrite(13, LOW);
            delay(250);
        }
    }

    display.clearDisplay();
    display.setTextSize(1);
    display.setTextColor(SSD1306_WHITE);
    display.setCursor(0, 0);
    display.display();
}

void hal_oled_clear(void) {
    display.clearDisplay();
}

void hal_oled_display(void) {
    display.display();
}

void hal_oled_draw_pixel(int x, int y, int color) {
    if (x < 0 || x >= SCREEN_WIDTH || y < 0 || y >= SCREEN_HEIGHT) {
        return;
    }
    display.drawPixel(x, y, color);
}

void hal_oled_fill_rect(int x, int y, int w, int h, int color) {
    display.fillRect(x, y, w, h, color);
}

void hal_oled_draw_text(int x, int y, const char* text) {
    display.setCursor(x, y);
    display.print(text);
}

void hal_oled_draw_bitmap(int x, int y, const uint8_t* bitmap,
                          int w, int h, int color) {
    display.drawBitmap(x, y, bitmap, w, h, color);
}
