||| Main game entry point
||| Ties together game logic and hardware

module Main

import Game.Types
import Game.State
import Game.Collision
import Game.Physics
import HAL.OLED
import HAL.Joystick
import HAL.Buzzer

%default total

||| Existential wrapper for game state (needed for the loop)
data SomeGameState : Type where
    MkSomeGameState : {st : GameStateType} -> GameState st -> SomeGameState

||| Star positions for background
stars : List (Nat, Nat)
stars = [(10, 20), (30, 45), (50, 10), (70, 30), (90, 50), (110, 15), (20, 55), (60, 40), (100, 25), (45, 5)]

||| Play a list of sound events
playSoundEvents : List SoundEvent -> IO ()
playSoundEvents [] = pure ()
playSoundEvents (e :: es) = do
    playSoundEvent e
    playSoundEvents es

||| Render the game based on current state
renderGame : {st : GameStateType} -> GameState st -> IO ()
renderGame (StartState hs) = do
    oledClear
    drawStars stars
    drawStartScreen hs
    oledDisplay

renderGame (PlayingState p bs es sc l) = do
    oledClear
    drawStars stars
    drawBullets bs
    drawEnemies es
    drawPlayer p
    drawHUD sc l
    oledDisplay

renderGame (GameOverState s isNew) = do
    oledClear
    drawStars stars
    drawGameOverScreen s isNew
    oledDisplay

||| Main game loop
gameLoop : SomeGameState -> IO ()
gameLoop (MkSomeGameState state) = do
    renderGame state
    buzzerUpdate
    delayMs 33
    input <- readJoystick
    let (st' ** (state', sfxEvents)) = updateGameState state input
    playSoundEvents sfxEvents
    gameLoop (MkSomeGameState state')

||| Initialize hardware and start game
main : IO ()
main = do
    oledInit
    joystickInit
    buzzerInit
    oledClear
    oledDisplay
    buzzerBgmStart
    delayMs 500
    gameLoop (MkSomeGameState (StartState 0))
