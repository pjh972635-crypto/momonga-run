import { loadFont } from "@remotion/fonts";
import {
  AbsoluteFill,
  Easing,
  Interactive,
  interpolate,
  staticFile,
  useCurrentFrame,
  useVideoConfig,
} from "remotion";

loadFont({
  family: "Black Han Sans",
  url: staticFile("BlackHanSans.woff2"),
});

// 글자 하나가 작게 시작해 살짝 커졌다가 제자리로 돌아오며 튀어나옵니다.
const PopLetter: React.FC<{ letter: string; delayInSeconds: number }> = ({
  letter,
  delayInSeconds,
}) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();

  return (
    <Interactive.Span
      name={letter}
      style={{
        display: "inline-block",
        scale: interpolate(
          frame,
          [delayInSeconds * fps, (delayInSeconds + 0.9) * fps],
          [0, 1],
          {
            extrapolateLeft: "clamp",
            extrapolateRight: "clamp",
            easing: Easing.spring({ damping: 9, stiffness: 160 }),
          },
        ),
        translate: interpolate(
          frame,
          [delayInSeconds * fps, (delayInSeconds + 0.9) * fps],
          ["0px 160px", "0px 0px"],
          {
            extrapolateLeft: "clamp",
            extrapolateRight: "clamp",
            easing: Easing.spring({ damping: 9, stiffness: 160 }),
          },
        ),
      }}
    >
      {letter}
    </Interactive.Span>
  );
};

export const Hello: React.FC<{ text: string }> = ({ text }) => {
  return (
    <AbsoluteFill
      style={{
        backgroundColor: "#FFD23F",
        justifyContent: "center",
        alignItems: "center",
      }}
    >
      <div
        style={{
          fontFamily: "Black Han Sans",
          fontSize: 210,
          lineHeight: 1.2,
          color: "#1F1A17",
          whiteSpace: "nowrap",
        }}
      >
        {Array.from(text).map((letter, i) => (
          <PopLetter key={i} letter={letter} delayInSeconds={0.2 + i * 0.12} />
        ))}
      </div>
    </AbsoluteFill>
  );
};
