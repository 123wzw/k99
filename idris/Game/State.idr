||| Game State Machine
||| Formalizes valid state transitions

module Game.State

import Game.Types
import Game.Collision
import Game.Physics
import HAL.Buzzer

%default total

||| Game states
public export
data GameStateType = StartScreen | Playing | GameOver

||| Input from joystick
public export
record JoystickInput where
    constructor MkJoystick
    x : Int  -- -1, 0, or 1
    y : Int  -- -1, 0, or 1
    fire : Bool

||| Vect-like structure for fixed-size entity lists
public export
data EntityList : EntityType -> Nat -> Type where
    Nil  : EntityList t Z
    (::) : Entity t -> EntityList t n -> EntityList t (S n)

||| Full game state, parameterized by game state type
||| This is a dependent type that ensures:
||| - In StartScreen: no entities needed
||| - In Playing: player, bullets, enemies exist
||| - In GameOver: final score preserved
public export
data GameState : GameStateType -> Type where
    ||| Start screen state
    StartState :
        (highScore : Nat) ->
        GameState StartScreen

    ||| Active game state with all entities
    PlayingState :
        (player : Entity Player) ->
        (bullets : EntityList Bullet n) ->
        (enemies : EntityList Enemy m) ->
        (score : Nat) ->
        (lives : Nat) ->
        {auto 0 validLives : lives > 0} ->
        GameState Playing

    ||| Game over state
    GameOverState :
        (finalScore : Nat) ->
        (wasHighScore : Bool) ->
        GameState GameOver

||| Valid state transitions
public export
data Transition : GameStateType -> GameStateType -> Type where
    ||| Start -> Playing (press fire)
    StartToPlay : Transition StartScreen Playing
    ||| Playing -> GameOver (no lives left)
    PlayToGameOver : Transition Playing GameOver
    ||| GameOver -> StartScreen (press fire)
    GameOverToStart : Transition GameOver StartScreen
    ||| Playing -> Playing (normal update)
    PlayToPlay : Transition Playing Playing

||| Score value for destroying an enemy
EnemyScore : Nat
EnemyScore = 100

||| Initial playing state
export
initPlayingState : Nat -> GameState Playing
initPlayingState highScore =
    PlayingState
        initPlayer
        Nil
        (createInitialEnemies 0)
        0
        3
  where
    createInitialEnemies : Nat -> EntityList Enemy 5
    createInitialEnemies startX =
        case mkEnemy startX 5 of
            Just e1 =>
                case mkEnemy (startX + 24) 5 of
                    Just e2 =>
                        case mkEnemy (startX + 48) 5 of
                            Just e3 =>
                                case mkEnemy (startX + 72) 5 of
                                    Just e4 =>
                                        case mkEnemy (startX + 96) 5 of
                                            Just e5 => e1 :: e2 :: e3 :: e4 :: e5 :: Nil
                                            Nothing => e1 :: e2 :: e3 :: e4 :: e4 :: Nil
                                        Nothing => e1 :: e2 :: e3 :: e3 :: e3 :: Nil
                                    Nothing => e1 :: e2 :: e2 :: e2 :: e2 :: Nil
                                Nothing => e1 :: e1 :: e1 :: e1 :: e1 :: Nil
                            Nothing => initFallback 5
                        Nothing => initFallback 5
                    Nothing => initFallback 5
    initFallback : (n : Nat) -> EntityList Enemy n
    initFallback Z = Nil
    initFallback (S k) =
        case mkEnemy 10 10 of
            Just e => e :: initFallback k
            Nothing => initFallback k

||| Filter out bullets that are off-screen
export
filterBullets : EntityList Bullet n -> (m : Nat ** EntityList Bullet m)
filterBullets Nil = (Z ** Nil)
filterBullets (b :: bs) with (filterBullets bs)
    | (m ** rest) =
        if bulletOffScreen b
            then (m ** rest)
            else (S m ** b :: rest)

||| Check for collisions between bullets and enemies
||| Returns (remaining bullets, remaining enemies, score gained)
export
processCollisions :
    EntityList Bullet n ->
    EntityList Enemy m ->
    (bn : Nat ** en : Nat ** (EntityList Bullet bn, EntityList Enemy en, Nat))
processCollisions Nil es = (Z ** (m ** (Nil, es, 0)))
processCollisions bullets Nil =
    let (bn ** bs') = filterBullets bullets
    in (bn ** (Z ** (bs', Nil, 0)))
processCollisions (b :: bs) (e :: es) =
    let (bn ** (en ** (bs', es', scoreRest))) = processCollisions bs es
    in if bulletEnemyCollision b e
        then (bn ** (en ** (bs', es', scoreRest + EnemyScore)))
        else (S bn ** (S en ** (b :: bs', e :: es', scoreRest)))

||| Update all entities
export
updateEntities :
    Entity Player -> EntityList Bullet n -> EntityList Enemy m ->
    JoystickInput ->
    (bn : Nat ** en : Nat ** (Entity Player, EntityList Bullet bn, EntityList Enemy en))
updateEntities player bullets enemies input =
    let player' = moveEntity player (x input * 3) (y input * 2)
        bullets1 = if fire input
            then case mkBullet
                    (x (topLeft (bbox player)) + PlayerWidth `div` 2 - 1)
                    (y (topLeft (bbox player)) - BulletHeight) of
                Just b => b :: bullets
                Nothing => bullets
            else bullets
        bullets2 = map updateEntity bullets1
        (bn ** filtered) = filterBullets bullets2
        enemies' = map updateEntity enemies
    in (bn ** (m ** (player', filtered, enemies')))
  where
    map : (Entity t -> Entity t) -> EntityList t k -> EntityList t k
    map f Nil = Nil
    map f (e :: es) = f e :: map f es

||| Check if any enemy has reached the bottom
export
checkEnemyReachedBottom : EntityList Enemy m -> Bool
checkEnemyReachedBottom Nil = False
checkEnemyReachedBottom (e :: es) =
    enemyReachedBottom e || checkEnemyReachedBottom es

||| Check if player collides with any enemy
||| Returns True if player collides with ANY active enemy
export
checkPlayerEnemyCollision : Entity Player -> EntityList Enemy m -> Bool
checkPlayerEnemyCollision player Nil = False
checkPlayerEnemyCollision player (e :: es) =
    playerEnemyCollision player e || checkPlayerEnemyCollision player es

||| Remove enemies that collide with player (they are destroyed)
||| Returns (remaining enemies, did collide flag)
export
removeCollidedEnemies :
    Entity Player -> EntityList Enemy m ->
    (n : Nat ** (EntityList Enemy n, Bool))
removeCollidedEnemies player Nil = (Z ** (Nil, False))
removeCollidedEnemies player (e :: es) with (removeCollidedEnemies player es)
    | (n ** (es', didCollideRest)) =
        if playerEnemyCollision player e
            then (n ** (es', True))
            else (S n ** (e :: es', didCollideRest))

||| Game state update function
||| Takes current state and input, returns new state plus sound events
export
updateGameState :
    {st : GameStateType} ->
    GameState st -> JoystickInput ->
    (st' : GameStateType ** (GameState st', List SoundEvent))
updateGameState (StartState hs) input =
    if fire input
        then (Playing ** (initPlayingState hs, [ShootSound, BgmStart]))
        else (StartScreen ** (StartState hs, []))
updateGameState (GameOverState s _) input =
    if fire input
        then (StartScreen ** (StartState s, []))
        else (GameOver ** (GameOverState s False, []))
updateGameState (PlayingState p bs es sc l) input =
    let (_ ** (_ ** (p', bs', es'))) = updateEntities p bs es input
        (_ ** (_ ** (bs'', es'', gained))) = processCollisions bs' es'
        newScore = sc + gained
        enemyAtBottom = checkEnemyReachedBottom es''
        (en ** (esAfterCollision, playerHit)) = removeCollidedEnemies p' es''
        shouldLoseLife = enemyAtBottom || playerHit
        shootSfx = if fire input then [ShootSound] else []
        destroySfx = if gained > 0 then [ExplosionSound] else []
    in if shouldLoseLife
        then let hitSfx = if playerHit then [PlayerHitSound] else [ExplosionSound]
             in case l of
                  S (S Z) => (Playing ** (PlayingState p' bs'' esAfterCollision newScore 2, shootSfx ++ destroySfx ++ hitSfx))
                  S Z => (Playing ** (PlayingState p' bs'' esAfterCollision newScore 1, shootSfx ++ destroySfx ++ hitSfx))
                  Z => (GameOver ** (GameOverState newScore True, shootSfx ++ destroySfx ++ [GameOverSound, BgmStop]))
                  S (S (S _)) => (Playing ** (PlayingState p' bs'' esAfterCollision newScore (l `minus` 1), shootSfx ++ destroySfx ++ hitSfx))
        else (Playing ** (PlayingState p' bs'' esAfterCollision newScore l, shootSfx ++ destroySfx))
  where
    minus : Nat -> Nat -> Nat
    minus Z _ = Z
    minus n Z = n
    minus (S k) (S j) = minus k j
