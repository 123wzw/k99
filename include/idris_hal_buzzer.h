/*
 * HAL: Buzzer Driver via PWM
 * Drives a passive buzzer using Arduino PWM for sound effects
 */

#ifndef IDRIS_HAL_BUZZER_H
#define IDRIS_HAL_BUZZER_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/* Initialize buzzer PWM pin */
void hal_buzzer_init(void);

/* Play a tone at given frequency (Hz) for given duration (ms)
 * frequency = 0 means stop playing */
void hal_buzzer_tone(uint16_t frequency, uint16_t duration_ms);

/* Stop any currently playing tone */
void hal_buzzer_stop(void);

/* Play explosion sound effect (descending noise burst) */
void hal_buzzer_explosion(void);

/* Play shooting sound effect (short high-pitched blip) */
void hal_buzzer_shoot(void);

/* Play player hit sound effect (low buzz) */
void hal_buzzer_player_hit(void);

/* Play game over sound effect (descending tones) */
void hal_buzzer_game_over(void);

/* Play background music tick (call each frame for continuous BGM) */
void hal_buzzer_bgm_tick(void);

/* Start background music */
void hal_buzzer_bgm_start(void);

/* Stop background music */
void hal_buzzer_bgm_stop(void);

/* Update buzzer state (call each frame, handles note timing) */
void hal_buzzer_update(void);

#ifdef __cplusplus
}
#endif

#endif /* IDRIS_HAL_BUZZER_H */
