export type SpeedRamp = { t: number; speed: number }[];

export type Fit = "cover" | "rot90" | "crop";

export type TransitionType = "cut" | "whip" | "push" | "zoomThrough" | "flash";

export type TransitionSpec =
  | TransitionType
  | { type: TransitionType; duration?: number; direction?: "left" | "right" | "up" | "down" };

export type CaptionSpec =
  | string
  | {
      text: string;
      /** One word (or several words, space separated) painted in the highlight colour. */
      highlight?: string;
      /** Seconds after the shot starts. Default 0. */
      at?: number;
      /** Seconds the caption stays. Default: until the shot (or its outgoing transition) ends. */
      duration?: number;
      /** "top" | "mid" | "low" or a centre y in px (clamped inside the safe box). Default "top". */
      y?: "top" | "mid" | "low" | number;
      /** Largest font size in px. Default 150. */
      maxFont?: number;
    };

export type EffectSpec = {
  type: "punchIn" | "shake" | "flash" | "numberPop";
  /** Seconds after the shot starts. */
  at: number;
  /** punchIn: scale added (0.04 = 4%). shake: pixels. flash: opacity 0..1. numberPop: size multiplier. */
  strength?: number;
  /** numberPop text. */
  text?: string;
  /** numberPop colour override. */
  color?: string;
};

export type ShotSpec = {
  src: string;
  in: number;
  out: number;
  speed?: number | SpeedRamp;
  fit?: Fit;
  /** Anchor 0..1 for cover and crop. Default 0.5. */
  x?: number;
  y?: number;
  /** Extra zoom, 1 = none. */
  zoom?: number;
  /** rot90 direction. Default "cw". */
  rotate?: "cw" | "ccw";
  caption?: CaptionSpec;
  effects?: EffectSpec[];
  transitionIn?: TransitionSpec;
};

export type AudioTrack = {
  id?: string;
  src: string;
  /** Seconds on the video timeline where the track starts. */
  at: number;
  /** Seconds into the file to start from. */
  from?: number;
  volume?: number;
  /** Id of another track; this track is lowered while that one plays. */
  duckUnder?: string;
  duckDb?: number;
  fadeIn?: number;
  /** Seconds of fade at the very end of the video. */
  fadeOut?: number;
  /** Filled in by prepare.mjs (ffprobe) when missing. */
  duration?: number;
};

export type EndCardSpec = {
  image?: string;
  line?: string;
  cta?: string;
  duration?: number;
  transitionIn?: TransitionSpec;
};

export type Style = {
  highlight?: string;
  ink?: string;
};

export type CutList = {
  name?: string;
  shots: ShotSpec[];
  audio?: AudioTrack[];
  endCard?: EndCardSpec;
  debugSafeBox?: boolean;
  style?: Style;
};
