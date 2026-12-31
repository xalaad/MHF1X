"use client";

import { useEffect, useRef, useState } from "react";
import { asset } from "@/lib/site";
import { Icon } from "./icons";
import words from "#locale/site.json" with { type: "json" };

const texts = words.music;

const SETTING = "music";
const VOLUME = 0.35;
const FADE = 0.4; // seconds

/**
 * The game's theme, which starts again where the game does it, without a gap. Browsers only allow sound after a
 * visitor has done something, so it starts with the first click or key, and is not loaded before. Off is remembered.
 */
export function Music() {
  const sound = useRef<{ context: AudioContext; volume: GainNode } | null>(null);
  const button = useRef<HTMLButtonElement>(null);
  const [playing, setPlaying] = useState(false);

  useEffect(() => {
    if (localStorage.getItem(SETTING) === "off") return;
    const start = (event: Event) => {
      stop();
      if (!button.current?.contains(event.target as Node)) play();
    };
    const stop = () => ["click", "keydown"].forEach((name) => removeEventListener(name, start));
    ["click", "keydown"].forEach((name) => addEventListener(name, start));
    return stop;
  }, []);

  useEffect(() => {
    const quiet = () => {
      const context = sound.current?.context;
      if (document.hidden) context?.suspend();
      else if (localStorage.getItem(SETTING) !== "off") context?.resume();
    };
    document.addEventListener("visibilitychange", quiet);
    return () => document.removeEventListener("visibilitychange", quiet);
  }, []);

  async function play() {
    setPlaying(true);
    if (!sound.current) {
      const context = new AudioContext();
      const volume = context.createGain();
      volume.gain.value = 0;
      volume.connect(context.destination);
      sound.current = { context, volume };
      try {
        const [data, loop] = await Promise.all([
          fetch(asset("/game/theme.mp3")).then((r) => r.arrayBuffer()), fetch(asset("/game/theme.json")).then((r) => r.json()),
        ]);
        const source = context.createBufferSource();
        source.buffer = await context.decodeAudioData(data);
        source.loop = true;
        source.loopStart = loop.start;
        source.loopEnd = loop.end;
        source.connect(volume);
        source.start();
      } catch {
        sound.current = null;
        setPlaying(false);
        return;
      }
    }
    const { context, volume } = sound.current;
    await context.resume();
    volume.gain.linearRampToValueAtTime(VOLUME, context.currentTime + FADE);
  }

  function toggle() {
    localStorage.setItem(SETTING, playing ? "off" : "on");
    if (!playing) return void play();
    setPlaying(false);
    sound.current?.context.suspend();
  }

  return (
    <button ref={button} type="button" onClick={toggle} aria-pressed={playing} aria-label={texts.music} title={playing ? texts.turnTheMusicOff : texts.turnTheMusicOn}
      className="tool">
      <Icon name={playing ? "music" : "silent"} />
    </button>
  );
}
