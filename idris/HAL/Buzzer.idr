||| Buzzer HAL - FFI bindings for PWM-driven buzzer
||| Provides sound effects and background music

module HAL.Buzzer

%default total

||| FFI: Initialize buzzer PWM pin
%foreign "C:hal_buzzer_init,idris_hal"
export
buzzerInit : IO ()

||| FFI: Play a tone at given frequency for duration
%foreign "C:hal_buzzer_tone,idris_hal"
export
buzzerTone : Int -> Int -> IO ()

||| FFI: Stop any currently playing tone
%foreign "C:hal_buzzer_stop,idris_hal"
export
buzzerStop : IO ()

||| FFI: Play explosion sound effect
%foreign "C:hal_buzzer_explosion,idris_hal"
export
buzzerExplosion : IO ()

||| FFI: Play shooting sound effect
%foreign "C:hal_buzzer_shoot,idris_hal"
export
buzzerShoot : IO ()

||| FFI: Play player hit sound effect
%foreign "C:hal_buzzer_player_hit,idris_hal"
export
buzzerPlayerHit : IO ()

||| FFI: Play game over sound effect
%foreign "C:hal_buzzer_game_over,idris_hal"
export
buzzerGameOver : IO ()

||| FFI: Start background music
%foreign "C:hal_buzzer_bgm_start,idris_hal"
export
buzzerBgmStart : IO ()

||| FFI: Stop background music
%foreign "C:hal_buzzer_bgm_stop,idris_hal"
export
buzzerBgmStop : IO ()

||| FFI: Update buzzer state (call each frame)
%foreign "C:hal_buzzer_update,idris_hal"
export
buzzerUpdate : IO ()

||| Sound effect event type
||| Used to communicate from game logic to sound system
public export
data SoundEvent = NoSound
                | ShootSound
                | ExplosionSound
                | PlayerHitSound
                | GameOverSound
                | BgmStart
                | BgmStop

||| Play a sound event
export
playSoundEvent : SoundEvent -> IO ()
playSoundEvent NoSound       = pure ()
playSoundEvent ShootSound    = buzzerShoot
playSoundEvent ExplosionSound = buzzerExplosion
playSoundEvent PlayerHitSound = buzzerPlayerHit
playSoundEvent GameOverSound = buzzerGameOver
playSoundEvent BgmStart      = buzzerBgmStart
playSoundEvent BgmStop       = buzzerBgmStop
