"use client";

import { useState } from "react";
import { asset } from "@/lib/site";

const ASKED = [
  { question: "How much longer will it live?", image: "hud.png", size: [1010, 246], answer: "The panel shows each monster's health, its ailments and what is left until a part breaks." },
  { question: "What does this monster drop?", image: "large-drops.png", size: [800, 454], answer: "Press triangle at the quest counter: every reward, carve and gathering point with its chance." },
  { question: "Where should I hit it?", image: "weakness.png", size: [800, 454], answer: "The Weakness tab colours the monster by how much each part takes from your kind of damage." },
  { question: "What will this meal do?", image: "meal.png", size: [800, 454], answer: "The forecast shows the effect of two foods and the chance of every Felyne skill." },
  { question: "Do I have to run back to my box?", image: "village-box.png", size: [800, 453], answer: "No. There is one beside the village elder, one in the Gathering Hall, and one box for the whole farm." },
  { question: "Is my blade still sharp?", image: "sharpness.png", size: [640, 480], answer: "The line in the blade gets shorter with each hit, until it drops to the next colour." },
];

/** The questions that every hunter has, and the screen of the mod that answers each. */
export function AskTheMod() {
  const [at, setAt] = useState(1);
  const { image, answer, size: [width, height] } = ASKED[at];
  return (
    <div className="grid gap-4 md:grid-cols-[20rem_1fr] md:items-start">
      <ul className="scroll-row bg-weave/80 max-md:gap-px md:block">
        {ASKED.map(({ question }, i) => (
          <li key={question} className="max-md:w-44 max-md:shrink-0"><button type="button" className="row h-full min-h-14 leading-tight" aria-pressed={i === at} onClick={() => setAt(i)}>{question}</button></li>
        ))}
      </ul>
      <figure className="panel" aria-live="polite">
        <div className="grid aspect-video place-items-center bg-black">
          <img key={image} src={asset(`/screens/${image}`)} alt="" width={width} height={height} loading="lazy" className="max-h-full w-full object-contain" />
        </div>
        <figcaption className="min-h-18 p-3 text-lg leading-snug">{answer}</figcaption>
      </figure>
    </div>
  );
}
