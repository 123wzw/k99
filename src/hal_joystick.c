/*
 * HAL Joystick Implementation
 * Analog joystick with fire button
 *
 * WIRING:
 * VCC    -> 3.3V or 5V
 * GND    -> GND
 * VRx    -> A0 (Analog pin 0)
 * VRy    -> A1 (Analog pin 1)
 * SW     -> Digital 2 (with pull-up)
 */

#include "idris_hal_joystick.h"
#include <Arduino.h>

/* Joystick pins */
#define JOY_X_PIN   A0
#define JOY_Y_PIN   A1
#define JOY_FIRE_PIN 2

/* Deadzone for analog readings */
#define DEADZONE 100
#define CENTER 512

void hal_joystick_init(void) {
    pinMode(JOY_X_PIN, INPUT);
    pinMode(JOY_Y_PIN, INPUT);
    pinMode(JOY_FIRE_PIN, INPUT_PULLUP);
}

int hal_joystick_read_x(void) {
    int val = analogRead(JOY_X_PIN);
    int delta = val - CENTER;

    if (delta > DEADZONE) {
        return 1;  /* Right */
    } else if (delta < -DEADZONE) {
        return -1; /* Left */
    } else {
        return 0;  /* Center */
    }
}

int hal_joystick_read_y(void) {
    int val = analogRead(JOY_Y_PIN);
    int delta = val - CENTER;

    if (delta > DEADZONE) {
        return 1;  /* Down (analog increases downward) */
    } else if (delta < -DEADZONE) {
        return -1; /* Up */
    } else {
        return 0;  /* Center */
    }
}

int hal_joystick_read_fire(void) {
    /* INPUT_PULLUP: LOW when pressed, HIGH when released */
    return (digitalRead(JOY_FIRE_PIN) == LOW) ? 1 : 0;
}

void hal_delay_ms(int ms) {
    if (ms > 0 && ms <= 10000) {
        delay((uint32_t)ms);
    }
}
