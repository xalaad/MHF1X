import words from "#locale/online.json" with { type: "json" };

const texts = words.mhxDownloads;
/** What the build scripts put into public/download. */
export const DOWNLOADS = [
  { file: "/download/MHX.apk", name: texts.downloadForAndroid, about: texts.android8OrNewer0 },
  { file: "/download/MHX.zip", name: texts.downloadForWindows, about: texts.windows10And11Unpack },
];
