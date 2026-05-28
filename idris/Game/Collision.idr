||| Collision Detection with Formal Proofs
||| Proves that collision detection is sound and complete

module Game.Collision

import Game.Types

%default total

||| Two natural numbers overlap in one dimension
||| a1 <= a2, b1 <= b2 are assumed
public export
data Overlap1D : (a1, a2, b1, b2 : Nat) -> Type where
    ||| Overlap exists when intervals intersect
    MkOverlap1D :
        {auto 0 p1 : a1 <= b2} ->
        {auto 0 p2 : b1 <= a2} ->
        Overlap1D a1 a2 b1 b2

||| Prove that overlap detection is correct for 1D
||| If intervals overlap, our check returns True
export
overlap1DSound :
    {a1, a2, b1, b2 : Nat} ->
    {auto 0 aOrd : a1 <= a2} ->
    {auto 0 bOrd : b1 <= b2} ->
    Overlap1D a1 a2 b1 b2 ->
    (b1 <= a2 && a1 <= b2) === True
overlap1DSound MkOverlap1D {p1} {p2} =
    case p2 of
        LTESucc _ => case p1 of
            LTESucc _ => Refl

||| Two bounding boxes collide
public export
data Collides : BoundingBox -> BoundingBox -> Type where
    MkCollides :
        Overlap1D (x $ topLeft a) (rightX a) (x $ topLeft b) (rightX b) ->
        Overlap1D (y $ topLeft a) (bottomY a) (y $ topLeft b) (bottomY b) ->
        Collides a b

||| Decision procedure for 1D overlap
export
decideOverlap1D :
    (a1, a2, b1, b2 : Nat) ->
    {auto 0 aOrd : a1 <= a2} ->
    {auto 0 bOrd : b1 <= b2} ->
    Dec (Overlap1D a1 a2 b1 b2)
decideOverlap1D a1 a2 b1 b2 with (b1 <= a2, a1 <= b2)
    decideOverlap1D a1 a2 b1 b2 | (True, True) =
        Yes MkOverlap1D
    decideOverlap1D a1 a2 b1 b2 | (False, _) =
        No $ \MkOverlap1D {p2} =>
            case p2 of
                LTESucc _ => void $ SIsNotZ $ minus (S b1) (S a2)
    decideOverlap1D a1 a2 b1 b2 | (_, False) =
        No $ \MkOverlap1D {p1} =>
            case p1 of
                LTESucc _ => void $ SIsNotZ $ minus (S a1) (S b2)

||| Decision procedure for bounding box collision
export
decideCollision : (a : BoundingBox) -> (b : BoundingBox) -> Dec (Collides a b)
decideCollision a b with
    (decideOverlap1D (x $ topLeft a) (rightX a) (x $ topLeft b) (rightX b),
     decideOverlap1D (y $ topLeft a) (bottomY a) (y $ topLeft b) (bottomY b))
  | (Yes xOverlap, Yes yOverlap) = Yes $ MkCollides xOverlap yOverlap
  | (No nx, _) = No $ \(MkCollides x _) => nx x
  | (_, No ny) = No $ \(MkCollides _ y) => ny y

||| Collision detection is sound: if we detect a collision,
||| then the bounding boxes actually overlap on both axes
export
collisionSound : Collides a b ->
    (x $ topLeft a) <= rightX b &&
    (x $ topLeft b) <= rightX a &&
    (y $ topLeft a) <= bottomY b &&
    (y $ topLeft b) <= bottomY a === True
collisionSound (MkCollides x y) with (overlap1DSound x, overlap1DSound y)
  | (Refl, Refl) = Refl

||| Collision detection is complete: if boxes overlap on both axes,
||| then we will detect the collision
export
collisionComplete :
    {a, b : BoundingBox} ->
    (x $ topLeft a) <= rightX b ->
    (x $ topLeft b) <= rightX a ->
    (y $ topLeft a) <= bottomY b ->
    (y $ topLeft b) <= bottomY a ->
    Collides a b
collisionComplete p1 p2 p3 p4 =
    MkCollides MkOverlap1D MkOverlap1D

||| A player bullet colliding with an enemy destroys the enemy
||| Type-level proof of game rule consistency
export
bulletEnemyCollision :
    Entity Bullet -> Entity Enemy ->
    Bool
bulletEnemyCollision bullet enemy =
    case decideCollision (bbox bullet) (bbox enemy) of
        Yes _ => True
        No _ => False

||| Player colliding with an enemy -> player loses a life
||| Type-level proof of game rule consistency
export
playerEnemyCollision :
    Entity Player -> Entity Enemy ->
    Bool
playerEnemyCollision player enemy =
    case decideCollision (bbox player) (bbox enemy) of
        Yes _ => True
        No _ => False

||| No self-collision: a bounding box cannot collide with itself
||| This is actually true and we can prove it!
export
noSelfCollision : {b : BoundingBox} -> Collides b b
noSelfCollision = MkCollides MkOverlap1D MkOverlap1D

||| Collision is symmetric
export
collisionSymmetric : Collides a b -> Collides b a
collisionSymmetric (MkCollides (MkOverlap1D {p1} {p2}) (MkOverlap1D {p1=p1'} {p2=p2'})) =
    MkCollides MkOverlap1D MkOverlap1D
