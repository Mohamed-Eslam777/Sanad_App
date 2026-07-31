"use client";

import Lottie from "lottie-react";
import animationData from "../../../../public/animations/hands_animation.json";

export function LottieLogo() {
  return (
    <Lottie
      animationData={animationData}
      loop={true}
      className="w-32 h-32 mx-auto mb-2"
    />
  );
}
