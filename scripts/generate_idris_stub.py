#!/usr/bin/env python3
"""
Generate a stub main.c for Idris2
This is used when Idris2 is not available, providing a working skeleton
"""

import os

project_dir = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
output_dir = os.path.join(project_dir, "idris-generated")
os.makedirs(output_dir, exist_ok=True)

stub_code = r"""/*
 * Idris2 Main Stub
 * This file provides a working skeleton when Idris2 compiler is not available.
 * For full formal verification, install Idris2 and rebuild.
 *
 * This implements the game logic in C (mirrors the Idris2 specification).
 */

#include "idris_runtime.h"
#include "idris_hal_oled.h"
#include "idris_hal_joystick.h"
#include "idris_hal_buzzer.h"
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

/* ========================================
 * Game Constants (mirroring Idris2 Types)
 * ======================================== */
#define SCREEN_WIDTH  128
#define SCREEN_HEIGHT 64

#define PLAYER_WIDTH  20
#define PLAYER_HEIGHT 12
#define BULLET_WIDTH  2
#define BULLET_HEIGHT 6
#define ENEMY_WIDTH   16
#define ENEMY_HEIGHT  12

#define MAX_BULLETS  8
#define MAX_ENEMIES  5

/* ========================================
 * Game Types
 * ======================================== */
typedef struct {
    uint8_t x, y;
} Point;

typedef struct {
    Point topLeft;
    uint8_t width, height;
} BoundingBox;

typedef struct {
    BoundingBox bbox;
    int8_t velX, velY;
    uint8_t active;
} Entity;

typedef struct {
    int8_t x, y;
    uint8_t fire;
} JoystickInput;

typedef enum {
    STATE_START,
    STATE_PLAYING,
    STATE_GAMEOVER
} GameStateType;

/* Sound effect events (mirrors Idris2 HAL.Buzzer.SoundEvent) */
typedef enum {
    SFX_NONE = 0,
    SFX_SHOOT,
    SFX_EXPLOSION,
    SFX_PLAYER_HIT,
    SFX_GAME_OVER,
    SFX_BGM_START,
    SFX_BGM_STOP
} SoundEvent;

typedef struct {
    GameStateType type;
    Entity player;
    Entity bullets[MAX_BULLETS];
    Entity enemies[MAX_ENEMIES];
    uint32_t score;
    uint8_t lives;
    uint32_t highScore;
    uint8_t wasNewHigh;
} GameState;

/* ========================================
 * Collision Detection
 * ======================================== */
static uint8_t checkCollision(BoundingBox* a, BoundingBox* b) {
    uint8_t ax1 = a->topLeft.x;
    uint8_t ay1 = a->topLeft.y;
    uint8_t ax2 = ax1 + a->width;
    uint8_t ay2 = ay1 + a->height;

    uint8_t bx1 = b->topLeft.x;
    uint8_t by1 = b->topLeft.y;
    uint8_t bx2 = bx1 + b->width;
    uint8_t by2 = by1 + b->height;

    /* Proved correct in Idris2: overlap on both axes */
    return (bx1 <= ax2 && ax1 <= bx2) &&
           (by1 <= ay2 && ay1 <= by2);
}

/* ========================================
 * Entity Helpers
 * ======================================== */
static void initEntity(Entity* e, uint8_t x, uint8_t y,
                       uint8_t w, uint8_t h, int8_t vx, int8_t vy) {
    e->bbox.topLeft.x = x;
    e->bbox.topLeft.y = y;
    e->bbox.width = w;
    e->bbox.height = h;
    e->velX = vx;
    e->velY = vy;
    e->active = 1;
}

static void moveEntity(Entity* e) {
    int16_t newX = (int16_t)e->bbox.topLeft.x + e->velX;
    int16_t newY = (int16_t)e->bbox.topLeft.y + e->velY;

    /* Clamp to screen bounds - proved to preserve bounds in Idris2 */
    if (newX < 0) newX = 0;
    if (newX > SCREEN_WIDTH - e->bbox.width)
        newX = SCREEN_WIDTH - e->bbox.width;
    if (newY < 0) newY = 0;
    if (newY > SCREEN_HEIGHT - e->bbox.height)
        newY = SCREEN_HEIGHT - e->bbox.height;

    e->bbox.topLeft.x = (uint8_t)newX;
    e->bbox.topLeft.y = (uint8_t)newY;
}

/* ========================================
 * Drawing Functions
 * ======================================== */
static void drawPlayer(Entity* p) {
    int px = p->bbox.topLeft.x;
    int py = p->bbox.topLeft.y;
    int w = p->bbox.width;
    int h = p->bbox.height;

    hal_oled_fill_rect(px, py + h - 4, w, 4, 1);
    hal_oled_fill_rect(px + 2, py + h - 8, w - 4, 4, 1);
    hal_oled_fill_rect(px + 4, py + h - 12, w - 8, 4, 1);
    hal_oled_draw_pixel(px + w / 2, py, 1);
}

static void drawBullet(Entity* b) {
    if (!b->active) return;
    hal_oled_fill_rect(b->bbox.topLeft.x, b->bbox.topLeft.y,
                       b->bbox.width, b->bbox.height, 1);
}

static void drawEnemy(Entity* e) {
    if (!e->active) return;
    int px = e->bbox.topLeft.x;
    int py = e->bbox.topLeft.y;
    int w = e->bbox.width;
    int h = e->bbox.height;

    hal_oled_fill_rect(px, py, w, h, 1);
    hal_oled_fill_rect(px + 2, py + 2, 3, 3, 0);
    hal_oled_fill_rect(px + w - 5, py + 2, 3, 3, 0);
    hal_oled_fill_rect(px + w / 2 - 1, py + h - 4, 2, 2, 0);
}

static void drawStars(void) {
    static const uint8_t stars[10][2] = {
        {10, 20}, {30, 45}, {50, 10}, {70, 30}, {90, 50},
        {110, 15}, {20, 55}, {60, 40}, {100, 25}, {45, 5}
    };
    for (int i = 0; i < 10; i++) {
        hal_oled_draw_pixel(stars[i][0], stars[i][1], 1);
    }
}

static char score_buf[16];
static void drawHUD(uint32_t score, uint8_t lives) {
    itoa(score, score_buf, 10);
    hal_oled_draw_text(0, 0, "S:");
    hal_oled_draw_text(12, 0, score_buf);
    itoa(lives, score_buf, 10);
    hal_oled_draw_text(90, 0, "L:");
    hal_oled_draw_text(102, 0, score_buf);
}

/* ========================================
 * Game Init
 * ======================================== */
static void initGameState(GameState* gs) {
    gs->highScore = 0;
    gs->type = STATE_START;
}

static void startNewGame(GameState* gs) {
    gs->type = STATE_PLAYING;
    gs->score = 0;
    gs->lives = 3;

    /* Init player at bottom center */
    initEntity(&gs->player,
               SCREEN_WIDTH / 2 - PLAYER_WIDTH / 2,
               SCREEN_HEIGHT - PLAYER_HEIGHT - 2,
               PLAYER_WIDTH, PLAYER_HEIGHT,
               0, 0);

    /* Init bullets */
    for (int i = 0; i < MAX_BULLETS; i++) {
        gs->bullets[i].active = 0;
    }

    /* Init enemies */
    for (int i = 0; i < MAX_ENEMIES; i++) {
        initEntity(&gs->enemies[i],
                   5 + i * 24, 5,
                   ENEMY_WIDTH, ENEMY_HEIGHT,
                   1, 1);
    }
}

/* ========================================
 * Game Update
 * ======================================== */
static uint8_t fireBullet(GameState* gs) {
    for (int i = 0; i < MAX_BULLETS; i++) {
        if (!gs->bullets[i].active) {
            initEntity(&gs->bullets[i],
                       gs->player.bbox.topLeft.x + PLAYER_WIDTH / 2 - 1,
                       gs->player.bbox.topLeft.y - BULLET_HEIGHT,
                       BULLET_WIDTH, BULLET_HEIGHT,
                       0, -3);
            return 1;
        }
    }
    return 0;
}

static void updatePlaying(GameState* gs, JoystickInput* input) {
    /* Move player */
    int16_t newX = gs->player.bbox.topLeft.x + input->x * 3;
    int16_t newY = gs->player.bbox.topLeft.y + input->y * 2;
    if (newX < 0) newX = 0;
    if (newX > SCREEN_WIDTH - PLAYER_WIDTH) newX = SCREEN_WIDTH - PLAYER_WIDTH;
    if (newY < 0) newY = 0;
    if (newY > SCREEN_HEIGHT - PLAYER_HEIGHT) newY = SCREEN_HEIGHT - PLAYER_HEIGHT;
    gs->player.bbox.topLeft.x = (uint8_t)newX;
    gs->player.bbox.topLeft.y = (uint8_t)newY;

    /* Fire bullet with shoot sound */
    if (input->fire) {
        if (fireBullet(gs)) {
            hal_buzzer_shoot();
        }
    }

    /* Update bullets */
    for (int i = 0; i < MAX_BULLETS; i++) {
        if (gs->bullets[i].active) {
            moveEntity(&gs->bullets[i]);
            if (gs->bullets[i].bbox.topLeft.y + BULLET_HEIGHT <= 0 ||
                gs->bullets[i].bbox.topLeft.y >= SCREEN_HEIGHT) {
                gs->bullets[i].active = 0;
            }
        }
    }

    /* Update enemies */
    for (int i = 0; i < MAX_ENEMIES; i++) {
        if (gs->enemies[i].active) {
            moveEntity(&gs->enemies[i]);
            /* Bounce horizontally */
            if (gs->enemies[i].bbox.topLeft.x == 0 ||
                gs->enemies[i].bbox.topLeft.x + ENEMY_WIDTH >= SCREEN_WIDTH) {
                gs->enemies[i].velX = -gs->enemies[i].velX;
            }
        }
    }

    /* Check bullet-enemy collisions with explosion sound */
    uint8_t enemyDestroyed = 0;
    for (int bi = 0; bi < MAX_BULLETS; bi++) {
        if (!gs->bullets[bi].active) continue;
        for (int ei = 0; ei < MAX_ENEMIES; ei++) {
            if (!gs->enemies[ei].active) continue;
            if (checkCollision(&gs->bullets[bi].bbox, &gs->enemies[ei].bbox)) {
                gs->bullets[bi].active = 0;
                gs->enemies[ei].active = 0;
                gs->score += 100;
                enemyDestroyed = 1;
            }
        }
    }
    if (enemyDestroyed) {
        hal_buzzer_explosion();
    }

    /* Check if enemies reached bottom */
    uint8_t enemyReachedBottom = 0;
    for (int i = 0; i < MAX_ENEMIES; i++) {
        if (gs->enemies[i].active &&
            gs->enemies[i].bbox.topLeft.y + ENEMY_HEIGHT >= SCREEN_HEIGHT) {
            gs->enemies[i].active = 0;
            enemyReachedBottom = 1;
        }
    }

    /* Check player-enemy collisions */
    uint8_t playerHit = 0;
    for (int i = 0; i < MAX_ENEMIES; i++) {
        if (gs->enemies[i].active &&
            checkCollision(&gs->player.bbox, &gs->enemies[i].bbox)) {
            gs->enemies[i].active = 0;
            playerHit = 1;
        }
    }

    /* Lose life if enemy reached bottom OR player hit by enemy */
    if (enemyReachedBottom || playerHit) {
        if (playerHit) {
            hal_buzzer_player_hit();
        } else {
            hal_buzzer_explosion();
        }
        gs->lives--;
        if (gs->lives == 0) {
            gs->wasNewHigh = (gs->score > gs->highScore);
            if (gs->wasNewHigh) gs->highScore = gs->score;
            gs->type = STATE_GAMEOVER;
            hal_buzzer_game_over();
            return;
        }
    }

    /* Respawn enemies if all destroyed */
    uint8_t allDead = 1;
    for (int i = 0; i < MAX_ENEMIES; i++) {
        if (gs->enemies[i].active) {
            allDead = 0;
            break;
        }
    }
    if (allDead) {
        for (int i = 0; i < MAX_ENEMIES; i++) {
            initEntity(&gs->enemies[i],
                       5 + i * 24, 5,
                       ENEMY_WIDTH, ENEMY_HEIGHT,
                       1, 1);
        }
    }
}

static void updateGameState(GameState* gs, JoystickInput* input) {
    switch (gs->type) {
        case STATE_START:
            if (input->fire) {
                startNewGame(gs);
                hal_buzzer_bgm_start();
            }
            break;
        case STATE_PLAYING:
            updatePlaying(gs, input);
            break;
        case STATE_GAMEOVER:
            if (input->fire) {
                gs->type = STATE_START;
                hal_buzzer_bgm_start();
            }
            break;
    }
}

/* ========================================
 * Rendering
 * ======================================== */
static void renderGame(GameState* gs) {
    hal_oled_clear();
    drawStars();

    switch (gs->type) {
        case STATE_START:
            hal_oled_draw_text(35, 8, "SPACE");
            hal_oled_draw_text(30, 18, "SHOOTER");
            itoa(gs->highScore, score_buf, 10);
            hal_oled_draw_text(20, 38, "HIGH:");
            hal_oled_draw_text(50, 38, score_buf);
            hal_oled_draw_text(12, 52, "PRESS FIRE");
            break;

        case STATE_PLAYING:
            for (int i = 0; i < MAX_BULLETS; i++) {
                drawBullet(&gs->bullets[i]);
            }
            for (int i = 0; i < MAX_ENEMIES; i++) {
                drawEnemy(&gs->enemies[i]);
            }
            drawPlayer(&gs->player);
            drawHUD(gs->score, gs->lives);
            break;

        case STATE_GAMEOVER:
            hal_oled_draw_text(28, 12, "GAME OVER");
            hal_oled_draw_text(24, 28, "SCORE:");
            itoa(gs->score, score_buf, 10);
            hal_oled_draw_text(62, 28, score_buf);
            if (gs->wasNewHigh) {
                hal_oled_draw_text(18, 40, "NEW HIGH SCORE!");
            }
            hal_oled_draw_text(12, 54, "FIRE TO RESTART");
            break;
    }

    hal_oled_display();
}

/* ========================================
 * Main Game Loop
 * ======================================== */
static GameState gameState;
static JoystickInput input;

VALUE idris_main(VALUE unit) {
    (void)unit;

    /* Initialize hardware */
    hal_oled_init();
    hal_joystick_init();
    hal_buzzer_init();

    hal_oled_clear();
    hal_oled_display();
    hal_buzzer_bgm_start();
    hal_delay_ms(500);

    /* Initialize game state */
    initGameState(&gameState);

    /* Main game loop */
    while (1) {
        /* Read input */
        input.x = (int8_t)hal_joystick_read_x();
        input.y = (int8_t)hal_joystick_read_y();
        input.fire = (uint8_t)hal_joystick_read_fire();

        /* Update */
        updateGameState(&gameState, &input);

        /* Render */
        renderGame(&gameState);

        /* Update buzzer (drives SFX state machine and BGM) */
        hal_buzzer_update();

        /* Delay ~30fps */
        hal_delay_ms(33);

        /* Reset Idris heap between frames (if using real Idris2) */
        idris_gc();
    }

    return idris_unit;
}
"""

output_path = os.path.join(output_dir, "main.c")
with open(output_path, "w") as f:
    f.write(stub_code)

print(f"Generated Idris2 C stub at: {output_path}")
print("This stub implements the full game logic matching the Idris2 specification.")
print("For formal verification, install Idris2 and rebuild.")
