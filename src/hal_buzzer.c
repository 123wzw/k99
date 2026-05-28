/*
 * HAL Buzzer Implementation
 * PWM-driven passive buzzer for sound effects and background music
 *
 * WIRING:
 * Buzzer(+) -> Digital 3 (PWM pin)
 * Buzzer(-) -> GND via 100ohm resistor
 *
 * Arduino Due PWM: Uses true analog PWM via DAC or digital pins
 * Arduino Uno PWM: Uses timer-based PWM on digital pins 3,5,6,9,10,11
 */

#include "idris_hal_buzzer.h"
#include <Arduino.h>

#define BUZZER_PIN 3

/* ========================================
 * Note Frequencies (Hz)
 * ======================================== */
#define NOTE_B0   31
#define NOTE_C1   33
#define NOTE_D1   37
#define NOTE_E1   41
#define NOTE_F1   44
#define NOTE_G1   49
#define NOTE_A1   55
#define NOTE_B1   62
#define NOTE_C2   65
#define NOTE_D2   73
#define NOTE_E2   82
#define NOTE_F2   87
#define NOTE_G2   98
#define NOTE_A2   110
#define NOTE_B2   123
#define NOTE_C3   131
#define NOTE_D3   147
#define NOTE_E3   165
#define NOTE_F3   175
#define NOTE_G3   196
#define NOTE_A3   220
#define NOTE_B3   247
#define NOTE_C4   262
#define NOTE_D4   294
#define NOTE_E4   330
#define NOTE_F4   349
#define NOTE_G4   392
#define NOTE_A4   440
#define NOTE_B4   494
#define NOTE_C5   523
#define NOTE_D5   587
#define NOTE_E5   659
#define NOTE_F5   698
#define NOTE_G5   784
#define NOTE_A5   880
#define NOTE_REST 0

/* ========================================
 * Sound Effect State Machine
 * ======================================== */
typedef enum {
    SFX_NONE = 0,
    SFX_SHOOT,
    SFX_EXPLOSION,
    SFX_PLAYER_HIT,
    SFX_GAME_OVER
} SfxType;

static volatile SfxType currentSfx = SFX_NONE;
static uint16_t sfxStep = 0;
static uint16_t sfxTimer = 0;

/* ========================================
 * Background Music State
 * ======================================== */
static volatile uint8_t bgmActive = 0;
static uint16_t bgmStep = 0;
static uint16_t bgmTimer = 0;

/* Simple space-themed background melody
 * Each entry: {frequency, duration_in_frames}
 * Played at ~30fps, so 3 frames = ~100ms
 */
typedef struct {
    uint16_t freq;
    uint8_t  dur;
} BgmNote;

/* Space theme melody - 32 notes, loops */
static const BgmNote bgmMelody[] = {
    {NOTE_E4, 6}, {NOTE_REST, 2}, {NOTE_G4, 4}, {NOTE_REST, 2},
    {NOTE_A4, 6}, {NOTE_REST, 2}, {NOTE_G4, 4}, {NOTE_REST, 2},
    {NOTE_E4, 4}, {NOTE_D4, 4}, {NOTE_C4, 6}, {NOTE_REST, 2},
    {NOTE_D4, 4}, {NOTE_E4, 4}, {NOTE_REST, 8},
    {NOTE_E4, 6}, {NOTE_REST, 2}, {NOTE_G4, 4}, {NOTE_REST, 2},
    {NOTE_A4, 8}, {NOTE_G4, 4}, {NOTE_REST, 2},
    {NOTE_E4, 4}, {NOTE_D4, 4}, {NOTE_C4, 8},
    {NOTE_D4, 6}, {NOTE_C4, 6}, {NOTE_REST, 8},
};
#define BGM_LENGTH (sizeof(bgmMelody) / sizeof(BgmNote))

/* ========================================
 * Core Buzzer Functions
 * ======================================== */

void hal_buzzer_init(void) {
    pinMode(BUZZER_PIN, OUTPUT);
    digitalWrite(BUZZER_PIN, LOW);
    currentSfx = SFX_NONE;
    sfxStep = 0;
    sfxTimer = 0;
    bgmActive = 0;
    bgmStep = 0;
    bgmTimer = 0;
}

void hal_buzzer_tone(uint16_t frequency, uint16_t duration_ms) {
    if (frequency == 0) {
        noTone(BUZZER_PIN);
        digitalWrite(BUZZER_PIN, LOW);
    } else {
#ifdef ARDUINO_SAM_DUE
        tone(BUZZER_PIN, frequency);
#else
        tone(BUZZER_PIN, frequency, duration_ms);
#endif
    }
}

void hal_buzzer_stop(void) {
    noTone(BUZZER_PIN);
    digitalWrite(BUZZER_PIN, LOW);
    currentSfx = SFX_NONE;
    sfxStep = 0;
}

/* ========================================
 * Sound Effects
 * ======================================== */

void hal_buzzer_explosion(void) {
    currentSfx = SFX_EXPLOSION;
    sfxStep = 0;
    sfxTimer = 0;
}

void hal_buzzer_shoot(void) {
    currentSfx = SFX_SHOOT;
    sfxStep = 0;
    sfxTimer = 0;
}

void hal_buzzer_player_hit(void) {
    currentSfx = SFX_PLAYER_HIT;
    sfxStep = 0;
    sfxTimer = 0;
}

void hal_buzzer_game_over(void) {
    currentSfx = SFX_GAME_OVER;
    sfxStep = 0;
    sfxTimer = 0;
    bgmActive = 0;
}

/* ========================================
 * BGM Functions
 * ======================================== */

void hal_buzzer_bgm_start(void) {
    bgmActive = 1;
    bgmStep = 0;
    bgmTimer = 0;
}

void hal_buzzer_bgm_stop(void) {
    bgmActive = 0;
    bgmStep = 0;
    bgmTimer = 0;
}

void hal_buzzer_bgm_tick(void) {
    if (!bgmActive) return;
    if (currentSfx != SFX_NONE) return;

    if (bgmTimer > 0) {
        bgmTimer--;
        return;
    }

    if (bgmStep >= BGM_LENGTH) {
        bgmStep = 0;
    }

    uint16_t freq = pgm_read_word(&bgmMelody[bgmStep].freq);
    uint8_t  dur  = pgm_read_byte(&bgmMelody[bgmStep].dur);

    if (freq == NOTE_REST) {
        hal_buzzer_stop();
    } else {
        hal_buzzer_tone(freq, dur * 33);
    }

    bgmTimer = dur - 1;
    bgmStep++;
}

/* ========================================
 * Update - Call Each Frame (~33ms)
 * Drives SFX state machine
 * ======================================== */

void hal_buzzer_update(void) {
    /* SFX has priority over BGM */
    if (currentSfx == SFX_NONE) {
        hal_buzzer_bgm_tick();
        return;
    }

    switch (currentSfx) {
        case SFX_SHOOT: {
            /* Quick ascending chirp: 3 steps */
            switch (sfxStep) {
                case 0: hal_buzzer_tone(880, 30);  sfxTimer = 1; sfxStep = 1; break;
                case 1: hal_buzzer_tone(1100, 20);  sfxTimer = 1; sfxStep = 2; break;
                case 2: hal_buzzer_stop(); sfxStep = 0; break;
                default: hal_buzzer_stop(); break;
            }
            if (sfxTimer > 0) sfxTimer--;
            break;
        }

        case SFX_EXPLOSION: {
            /* Descending noise: 6 steps */
            switch (sfxStep) {
                case 0: hal_buzzer_tone(600, 50);  sfxTimer = 1; sfxStep = 1; break;
                case 1: hal_buzzer_tone(400, 50);  sfxTimer = 1; sfxStep = 2; break;
                case 2: hal_buzzer_tone(250, 60);  sfxTimer = 1; sfxStep = 3; break;
                case 3: hal_buzzer_tone(150, 80);  sfxTimer = 2; sfxStep = 4; break;
                case 4: hal_buzzer_tone(80, 100);  sfxTimer = 2; sfxStep = 5; break;
                case 5: hal_buzzer_stop(); sfxStep = 0; break;
                default: hal_buzzer_stop(); break;
            }
            if (sfxTimer > 0) sfxTimer--;
            break;
        }

        case SFX_PLAYER_HIT: {
            /* Low buzz: 4 steps */
            switch (sfxStep) {
                case 0: hal_buzzer_tone(200, 80);  sfxTimer = 2; sfxStep = 1; break;
                case 1: hal_buzzer_tone(150, 80);  sfxTimer = 2; sfxStep = 2; break;
                case 2: hal_buzzer_tone(100, 100); sfxTimer = 2; sfxStep = 3; break;
                case 3: hal_buzzer_stop(); sfxStep = 0; break;
                default: hal_buzzer_stop(); break;
            }
            if (sfxTimer > 0) sfxTimer--;
            break;
        }

        case SFX_GAME_OVER: {
            /* Descending sad tones: 8 steps */
            switch (sfxStep) {
                case 0: hal_buzzer_tone(NOTE_E4, 200); sfxTimer = 6; sfxStep = 1; break;
                case 1: hal_buzzer_tone(NOTE_D4, 200); sfxTimer = 6; sfxStep = 2; break;
                case 2: hal_buzzer_tone(NOTE_C4, 300); sfxTimer = 9; sfxStep = 3; break;
                case 3: hal_buzzer_tone(NOTE_B3, 300); sfxTimer = 9; sfxStep = 4; break;
                case 4: hal_buzzer_tone(NOTE_A3, 400); sfxTimer = 12; sfxStep = 5; break;
                case 5: hal_buzzer_tone(NOTE_E3, 600); sfxTimer = 18; sfxStep = 6; break;
                case 6: hal_buzzer_stop(); sfxStep = 0; break;
                default: hal_buzzer_stop(); break;
            }
            if (sfxTimer > 0) sfxTimer--;
            break;
        }

        default:
            hal_buzzer_stop();
            break;
    }
}
