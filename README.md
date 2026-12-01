# Moonlit Fan

A bamboo fan unfolds to reveal Mount Fuji, a vermilion sun, and a branch of plum blossoms. Look closely and you can see how the blue and lilac wash is made of punctuation, and the sun is a small circle of numbers and percent signs.

<img src="assets/live-preview.gif" width="720" alt="An ASCII folding fan opens from a narrow bundle into a blue and lilac fan printed with Mount Fuji, a red sun, and pink plum blossoms.">

## Run it on your Mac

The artwork runs in its own macOS window. It uses Swift, AppKit, and Core Text. If your Mac needs the Swift toolchain, run `xcode-select --install` first.

**From Terminal**, download or clone the repository, open its folder, and run the following command.

```sh
/usr/bin/swift -O MoonlitFan.swift
```

**From VS Code**, open the repository folder, select `MoonlitFan.swift`, and press **F5** (or **Run → Start Debugging**). The included **Moonlit Fan** configuration launches the same Swift program.

| In the artwork window | What happens |
| --- | --- |
| On launch | The fan opens over 4.2 seconds and holds the final pose. |
| Space | Fold the fan back to its starting pose and play again. |
| Esc | Close the window. |

With **Reduce Motion** enabled in macOS, the window opens on the finished fan.

## Inside the folds

Thirty paper faces pivot around a shared hinge. Each face carries a slice of the same print, so the snowy ridge and branches stay connected as the folds change angle. A 172-column by 78-row grid samples the resulting image. Slashes trace diagonal edges, digits fill the indigo slopes, and small punctuation marks catch the light on the paper.

[Explore the Swift source](MoonlitFan.swift) · [See how the artwork is drawn](HOW_IT_WORKS.md) · [View the flat print](assets/moon-print.png)
