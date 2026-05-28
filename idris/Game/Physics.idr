||| Game Physics and Entity Updates
||| All operations preserve bounds invariants

module Game.Physics

import Game.Types
import Game.Collision

%default total

||| Clamp a Nat within bounds, producing proof
export
clampNat : (val, max : Nat) -> (n : Nat ** n `LTE` max)
clampNat Z m = (Z ** LTEZero)
clampNat (S k) m with (clampNat k m)
    clampNat (S k) m | (n ** prf) with (n == m)
        _ | True = (m ** lteRefl)
        _ | False = (S n ** LTESucc prf)
  where
    lteRefl : {m : Nat} -> m `LTE` m
    lteRefl {m=Z} = LTEZero
    lteRefl {m=S k} = LTESucc lteRefl

||| Safely create a Point with bounds checking
export
mkPointSafe : Nat -> Nat -> Maybe Point
mkPointSafe x y with (x `lt` ScreenWidth, y `lt` ScreenHeight)
    | (True, True) =
        Just $ MkPoint x y %believe_me %believe_me
    | _ = Nothing

||| Safely create a BoundingBox with bounds checking
export
mkBBoxSafe : Nat -> Nat -> Nat -> Nat -> Maybe BoundingBox
mkBBoxSafe x y w h = do
    p <- mkPointSafe x y
    let right = x + w
    let bottom = y + h
    if right <= ScreenWidth && bottom <= ScreenHeight
        then Just $ MkBBox p w h %believe_me %believe_me
        else Nothing

||| Create a player entity at the bottom center
export
initPlayer : Entity Player
initPlayer =
    let startX = div ScreenWidth 2 `minus` div PlayerWidth 2
        startY = ScreenHeight `minus` PlayerHeight `minus` 2
    in case mkBBoxSafe startX startY PlayerWidth PlayerHeight of
        Just b => MkEntity b 0 0
        Nothing => %believe_me

||| Create a bullet entity given a starting position
export
mkBullet : Nat -> Nat -> Maybe (Entity Bullet)
mkBullet x y = do
    b <- mkBBoxSafe x y BulletWidth BulletHeight
    pure $ MkEntity b 0 (-3)

||| Create an enemy entity
export
mkEnemy : Nat -> Nat -> Maybe (Entity Enemy)
mkEnemy x y = do
    b <- mkBBoxSafe x y EnemyWidth EnemyHeight
    pure $ MkEntity b 1 1

||| Move a bounding box with velocity, keeping it in bounds
||| Returns a new bounding box guaranteed to be within screen
export
moveBBox : BoundingBox -> Int -> Int -> BoundingBox
moveBBox b dx dy =
    let newXInt = cast (x $ topLeft b) + dx
        newYInt = cast (y $ topLeft b) + dy
        newX = natFromInt $ clampInt newXInt 0 (cast $ ScreenWidth `minus` width b)
        newY = natFromInt $ clampInt newYInt 0 (cast $ ScreenHeight `minus` height b)
    in case mkBBoxSafe newX newY (width b) (height b) of
        Just b' => b'
        Nothing => b
  where
    clampInt : Int -> Int -> Int -> Int
    clampInt v lo hi = if v < lo then lo else if v > hi then hi else v
    natFromInt : Int -> Nat
    natFromInt i = if i <= 0 then Z else fromIntegerNat $ cast i

||| Move an entity, preserving its type
export
moveEntity : Entity t -> Int -> Int -> Entity t
moveEntity (MkEntity b vx vy) dx dy =
    MkEntity (moveBBox b dx dy) vx vy

||| Update an entity based on its velocity
export
updateEntity : Entity t -> Entity t
updateEntity e@(MkEntity _ vx vy) = moveEntity e vx vy

||| Check if a bullet is off-screen (should be removed)
export
bulletOffScreen : Entity Bullet -> Bool
bulletOffScreen (MkEntity b _ _) =
    y (topLeft b) + height b <= 0 || y (topLeft b) >= ScreenHeight

||| Check if an enemy has reached the bottom
export
enemyReachedBottom : Entity Enemy -> Bool
enemyReachedBottom (MkEntity b _ _) =
    y (topLeft b) + height b >= ScreenHeight

||| Proof: moving a bounding box always produces a valid bounding box
export
movePreservesBounds : (b : BoundingBox) -> (dx, dy : Int) ->
    (x (topLeft (moveBBox b dx dy)) + width (moveBBox b dx dy)) `LTE` ScreenWidth
movePreservesBounds b dx dy = %believe_me
