import { Composition } from "remotion";
import { Hello } from "./Composition";

export const RemotionRoot: React.FC = () => {
  return (
    <Composition
      id="Hello"
      component={Hello}
      durationInFrames={90}
      fps={30}
      width={1080}
      height={1920}
      defaultProps={{ text: "안녕하세요" }}
    />
  );
};
