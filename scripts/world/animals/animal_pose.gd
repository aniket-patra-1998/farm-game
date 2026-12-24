class_name AnimalPose
extends RefCounted
## One frame of an animal's body: where it is in its walk, where its head is, what its eyes, ears, tail
## and wings are doing. AnimalBehaviour writes it every frame; AnimalArt draws from it. A fresh pose is
## the animal standing still, head up, eyes open: what menus, previews and the art references show.

var time := 0.0      ## seconds this animal has been alive on screen (for small idle motions)
var gait := 0.0      ## 0..1 through one walk cycle; advances with distance walked, so feet never slide
var stride := 0.0    ## 0 standing .. 1 walking: blends the legs between rest and the walk cycle
var head := 0.0      ## 0 head up .. 1 head down (grazing, pecking, rooting)
var look := 0.0      ## -1..1: the head tilts up or down a little while the animal looks around
var jaw := 0.0       ## -1..1 chewing
var blink := 0.0     ## 0 open .. 1 shut
var ear := 0.0       ## 0 at rest .. 1 mid-flick
var tail := 0.0      ## radians the tail swings from its rest angle
var shake := 0.0     ## 0..1 through a shake of its coat (a long coat, now and then); 0 when it isn't shaking
var breath := 0.0    ## -1..1, the slow rise and fall of the body
var wing := 0.0      ## birds: 0 folded .. 1 fully open
var beat := 0.0      ## birds: 0..1 through a beat of its wings, from the top (WingBeat)
var tall := 0.0      ## birds: 0 as it stands .. 1 drawn up tall, its breast out, to beat its wings
var display := 0.0   ## turkeys: 0 tail down .. 1 fanned out
var hop := 0.0       ## rabbits: 0 on the ground .. 1 top of a hop
var sit := 0.0       ## 0 standing .. 1 sat down: its rear lowered, its front up (a pig in the mud trough)
# What its whole body does in its trick (AnimalTrick), besides its parts above:
var in_trick := false
var crouch := 0.0    ## down on bent knees, its feet where they were
var fore := 0.0      ## its forelegs curled up
var hind := 0.0      ## its hind legs drawn up under it
var maw := 0.0       ## its mouth wide open (a roar, a howl, a yawn: the wild ones)
var nose_up := 0.0   ## its nose lifted to the sky (the wild ones)
var howl := 0.0      ## sat down, chest up, its muzzle to the sky (a wolf)
var upright := 0.0   ## sat up on its rump like a teddy (a bear)
var stretch := 0.0   ## a cat's long bow: chest down, forepaws out, rump up (the wild ones)
var kick := 0.0      ## its hind legs kicked out behind
var lift := 0.0      ## off the ground, in its own heights
var spin := 0.0      ## turns round, on the spot
var rear := 0.0      ## radians tipped back about its hind feet (+: front up; -: about its fore feet, rump up)
var tumble := 0.0    ## radians rolled about its length, lying on the ground at a quarter turn
var puff := 0.0      ## swollen (+) by this share of its size
var press := 0.0     ## pressed flat (+) or stretched up (-) by this share
var lie := 0.0       ## 0 up .. 1 lying down awake, its legs folded under it, its head up
var sleep := 0.0     ## 0 awake .. 1 asleep in its family's own way (lying down, head tucked back, dozing on its feet)


## A pose for something shown still: the same for every frame, so pictures can be compared.
static func rest() -> AnimalPose:
	return AnimalPose.new()
