# Languages

One folder for each language, with every text of the site. Only English is there now.

- `locale.json`: the language's code, its name, the direction it is written in and how it writes numbers.
- `game.json`: names and texts of the game. They are in the database already, so the English file is empty. What a language has here is shown instead of what the database has.
- `terms.json`: fixed words of the game, like elements, kinds of weapons and places. The code knows them by their English name, on the left.
- `changelog-entries.json`: all versions, newest first.
- All others: the texts of the pages, by the part of the site they are on.

In a text, `{name}` is a place for a value and `<link>…</link>` is a link or bold: both stay as they are. A text with `one` and `other` depends on a number. A language can have more of those forms: zero, two, few, many.

`npm run locale -- fr` makes a new language with all English texts, those of the database included. Run it again after a change: it adds what is new.

`#locale` in `package.json` says which language is shown. The search at the top finds the English names of the game only, because its index is a part of the database.
