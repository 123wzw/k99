||| Hardware Abstraction Layer
||| FFI bindings for Arduino hardware (SPI OLED, Joystick)

module HAL.OLED

import Game.Types
import Game.State

%default total

||| FFI: Initialize OLED display via SPI
%foreign "C:hal_oled_init,idris_hal"
export
oledInit : IO ()

||| FFI: Clear the OLED display
%foreign "C:hal_oled_clear,idris_hal"
export
oledClear : IO ()

||| FFI: Display the buffer
%foreign "C:hal_oled_display,idris_hal"
export
oledDisplay : IO ()

||| FFI: Draw a pixel
%foreign "C:hal_oled_draw_pixel,idris_hal"
export
oledDrawPixel : Int -> Int -> Int -> IO ()

||| FFI: Draw a filled rectangle
%foreign "C:hal_oled_fill_rect,idris_hal"
export
oledFillRect : Int -> Int -> Int -> Int -> Int -> IO ()

||| FFI: Draw text
%foreign "C:hal_oled_draw_text,idris_hal"
export
oledDrawText : Int -> Int -> String -> IO ()

||| FFI: Draw a bitmap
%foreign "C:hal_oled_draw_bitmap,idris_hal"
export
oledDrawBitmap : Int -> Int -> Ptr -> Int -> Int -> Int -> IO ()

||| Monochrome color constants
public export
BLACK : Int
BLACK = 0

public export
WHITE : Int
WHITE = 1

public export
INVERSE : Int
INVERSE = 2

||| Draw player ship (simple triangle/arrow shape)
export
drawPlayer : Entity Player -> IO ()
drawPlayer (MkEntity bbox _ _) =
    let px = cast $ x $ topLeft bbox
        py = cast $ y $ topLeft bbox
        w = cast $ width bbox
        h = cast $ height bbox
    in do
        oledFillRect px (py + h - 4) w 4 WHITE
        oledFillRect (px + 2) (py + h - 8) (w - 4) 4 WHITE
        oledFillRect (px + 4) (py + h - 12) (w - 8) 4 WHITE
        oledDrawPixel (px + w `div` 2) py WHITE

||| Draw bullet
export
drawBullet : Entity Bullet -> IO ()
drawBullet (MkEntity bbox _ _) =
    let px = cast $ x $ topLeft bbox
        py = cast $ y $ topLeft bbox
        w = cast $ width bbox
        h = cast $ height bbox
    in oledFillRect px py w h WHITE

||| Draw enemy ship (blocky invader style)
export
drawEnemy : Entity Enemy -> IO ()
drawEnemy (MkEntity bbox _ _) =
    let px = cast $ x $ topLeft bbox
        py = cast $ y $ topLeft bbox
        w = cast $ width bbox
        h = cast $ height bbox
    in do
        oledFillRect px py w h WHITE
        oledFillRect (px + 2) (py + 2) 3 3 BLACK
        oledFillRect (px + w - 5) (py + 2) 3 3 BLACK
        oledFillRect (px + w `div` 2 - 1) (py + h - 4) 2 2 BLACK

||| Draw all bullets in a list
export
drawBullets : EntityList Bullet n -> IO ()
drawBullets Nil = pure ()
drawBullets (b :: bs) = do
    drawBullet b
    drawBullets bs

||| Draw all enemies in a list
export
drawEnemies : EntityList Enemy m -> IO ()
drawEnemies Nil = pure ()
drawEnemies (e :: es) = do
    drawEnemy e
    drawEnemies es

||| Draw score and lives HUD
export
drawHUD : Nat -> Nat -> IO ()
drawHUD score lives = do
    oledDrawText 0 0 $ "S:" ++ show score
    oledDrawText 90 0 $ "L:" ++ show lives

||| Draw start screen
export
drawStartScreen : Nat -> IO ()
drawStartScreen highScore = do
    oledDrawText 35 8 "SPACE"
    oledDrawText 30 18 "SHOOTER"
    oledDrawText 20 38 $ "HIGH:" ++ show highScore
    oledDrawText 12 52 "PRESS FIRE"

||| Draw game over screen
export
drawGameOverScreen : Nat -> Bool -> IO ()
drawGameOverScreen finalScore isNewHigh = do
    oledDrawText 28 12 "GAME OVER"
    oledDrawText 24 28 $ "SCORE:" ++ show finalScore
    if isNewHigh
        then oledDrawText 18 40 "NEW HIGH SCORE!"
        else pure ()
    oledDrawText 12 54 "FIRE TO RESTART"

||| Draw stars background (simple pattern)
export
drawStars : List (Nat, Nat) -> IO ()
drawStars Nil = pure ()
drawStars ((sx, sy) :: rest) = do
    oledDrawPixel (cast sx) (cast sy) WHITE
    drawStars rest
