||| Space Shooter Game Core Logic
||| Formal verification of collision detection and game physics
||| Target: Arduino Due via Idris2 -> C code generation

module Game.Types

%default total

||| Screen dimensions for SSD1306 OLED (128x64)
public export
ScreenWidth : Nat
ScreenWidth = 128

public export
ScreenHeight : Nat
ScreenHeight = 64

||| Represents a point in 2D space with bounds proof
public export
record Point where
    constructor MkPoint
    x : Nat
    y : Nat
    0 xInBounds : x `LT` ScreenWidth
    0 yInBounds : y `LT` ScreenHeight

||| Represents a rectangular bounding box
||| The bounds carry proof that they fit within the screen
public export
record BoundingBox where
    constructor MkBBox
    topLeft : Point
    width : Nat
    height : Nat
    0 wInBounds : (x topLeft + width) `LTE` ScreenWidth
    0 hInBounds : (y topLeft + height) `LTE` ScreenHeight

||| Get the right edge X coordinate
public export
rightX : BoundingBox -> Nat
rightX b = x (topLeft b) + width b

||| Get the bottom edge Y coordinate
public export
bottomY : BoundingBox -> Nat
bottomY b = y (topLeft b) + height b

||| Entity types in the game
public export
data EntityType = Player | Bullet | Enemy

||| Game entity with bounding box and velocity
public export
record Entity (t : EntityType) where
    constructor MkEntity
    bbox : BoundingBox
    velX : Int
    velY : Int

||| Player ship (wider than tall)
public export
PlayerWidth : Nat
PlayerWidth = 20

public export
PlayerHeight : Nat
PlayerHeight = 12

||| Bullet (small and fast)
public export
BulletWidth : Nat
BulletWidth = 2

public export
BulletHeight : Nat
BulletHeight = 6

||| Enemy ship
public export
EnemyWidth : Nat
EnemyWidth = 16

public export
EnemyHeight : Nat
EnemyHeight = 12

||| Maximum number of bullets on screen
public export
MaxBullets : Nat
MaxBullets = 8

||| Maximum number of enemies
public export
MaxEnemies : Nat
MaxEnemies = 5
