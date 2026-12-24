export type AvatarPack = "doodles" | "blocks" | "profiles" | "bloom";
export type AvatarVariant = AvatarPack | "all";
export type AvatarMotion = "auto" | "hover" | "always" | "off";
export type AvatarShape = "auto" | "circle" | "squircle" | "square";
export type ProfileReaction = "delight" | "curious" | "sleepy";
export interface CompiledAvatar {
    readonly id: string;
    readonly slug: string;
    readonly pack: AvatarPack;
    readonly name: string;
    readonly viewBox: string;
    readonly defaultBg: string;
    readonly defaultInk?: string;
    readonly blobPath?: string;
    readonly defaultClip?: string;
    readonly clipTopY?: number;
    readonly topFill?: string;
    readonly framedFill?: string;
    readonly framedOverlay?: string;
    readonly framedHair?: string;
    readonly hideHeadwearOnFramed?: boolean;
    readonly rootClass?: string;
    readonly baseRules?: string;
    readonly animRules: string;
    readonly keyframes: string;
    readonly body: string;
}
export type DoodleAvatarId = "doodles/side-eye" | "doodles/frustrated" | "doodles/frowning" | "doodles/gritting-teeth" | "doodles/outraged" | "doodles/grimacing" | "doodles/unimpressed" | "doodles/sulking" | "doodles/squealing" | "doodles/tongue-out" | "doodles/winking" | "doodles/sparkling" | "doodles/starry-grin" | "doodles/smirking" | "doodles/blissful" | "doodles/beaming" | "doodles/laughing-tear" | "doodles/sunglasses" | "doodles/heart-eyes" | "doodles/shy";
export type BlockAvatarId = "blocks/dismayed-towers" | "blocks/bright-eyed" | "blocks/bummed-stagger" | "blocks/tall-deadpan" | "blocks/side-eye-smirk" | "blocks/suspicious-glare" | "blocks/squint-grumble" | "blocks/manic-glee" | "blocks/unbothered-lids" | "blocks/shocked-monolith" | "blocks/mischievous-plot" | "blocks/zen-bliss" | "blocks/existential-void" | "blocks/furious-furnace" | "blocks/shy-glance" | "blocks/wink-swagger" | "blocks/dizzy-scale" | "blocks/snooze-drift" | "blocks/cheeky-bleb" | "blocks/ecstatic-pop" | "blocks/sunny-grin" | "blocks/curious-tilt" | "blocks/cozy-doze" | "blocks/gentle-calm" | "blocks/starry-beam" | "blocks/thoughtful-hm";
export type ProfileAvatarId = "profiles/bald-moustache" | "profiles/blue-boater" | "profiles/blue-visor" | "profiles/brush-pompadour" | "profiles/charcoal-fade" | "profiles/chestnut-fringe" | "profiles/combed-side-part" | "profiles/copper-side-part" | "profiles/crown-tuft" | "profiles/felt-fedora" | "profiles/first-curl" | "profiles/flat-top" | "profiles/floppy-dog" | "profiles/flower-bob" | "profiles/golden-quiff" | "profiles/green-helmet" | "profiles/grey-ball-cap" | "profiles/hero-side-part" | "profiles/hero-yellow-band" | "profiles/notched-fringe" | "profiles/rolled-quiff" | "profiles/round-frames" | "profiles/scalloped-bob" | "profiles/silver-bun" | "profiles/square-frames" | "profiles/swept-bun" | "profiles/tabby-cat" | "profiles/temple-comb" | "profiles/victory-roll" | "profiles/warm-receding" | "profiles/yellow-bow" | "profiles/yellow-hard-hat";
export type BloomAvatarId = "bloom/chuckle" | "bloom/peeking" | "bloom/drowsy" | "bloom/wink" | "bloom/oops" | "bloom/pout" | "bloom/smirk" | "bloom/giddy";
export type AvatarId = DoodleAvatarId | BlockAvatarId | ProfileAvatarId | BloomAvatarId;
//# sourceMappingURL=types.d.ts.map