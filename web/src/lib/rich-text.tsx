import { Fragment, type ReactNode } from "react";

type Value = ReactNode | ((inner: ReactNode) => ReactNode);

/** Like fillIn, for a text with <links> and other marks in it: each has a function that gets what is between them. */
export function richText(text: string, values: Record<string, Value>): ReactNode {
  return text.split(/(<(\w+)>.*?<\/\2>|\{\w+\})/g).map((part, i, all) => {
    if (i % 3 === 2) return null; // the name of the mark before it
    const mark = i % 3 === 1 ? all[i + 1] : undefined;
    if (mark) {
      const wrap = values[mark];
      const inner = richText(part.slice(mark.length + 2, -mark.length - 3), values);
      return <Fragment key={i}>{typeof wrap === "function" ? wrap(inner) : inner}</Fragment>;
    }
    const name = i % 3 === 1 ? part.slice(1, -1) : "";
    return <Fragment key={i}>{name in values ? (values[name] as ReactNode) : part}</Fragment>;
  });
}
