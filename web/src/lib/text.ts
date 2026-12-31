// The texts of the site are in src/locales, one folder for each language. package.json says which one #locale is.
import locale from "#locale/locale.json" with { type: "json" };

export const LOCALE = locale;

/** A text in as many forms as the language has for numbers. */
export type Forms = { other: string } & Partial<Record<Intl.LDMLPluralRule, string>>;

const numbers = new Intl.NumberFormat(locale.numbers);
const rules = new Intl.PluralRules(locale.code);

export const number = (n: number) => numbers.format(n);

const shown = (value: unknown) => (value === undefined || value === null || typeof value === "boolean" ? "" : String(value));

/** Puts the values into the {places} of a text. */
export const fillIn = (text: string, values: Record<string, unknown>) =>
  text.replace(/\{(\w+)\}/g, (place, name) => (name in values ? shown(values[name]) : place));

/** "1 quest", "2 quests" */
export const countOf = (forms: Forms, n: number) => fillIn(forms[rules.select(n)] ?? forms.other, { n: number(n) });
