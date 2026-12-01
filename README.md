# Moonlit Fan

A bamboo fan unfolds to reveal Mount Fuji, a vermilion sun, and a branch of plum blossoms. Look closely and you can see how the blue and lilac wash is made of punctuation, and the sun is a small circle of numbers and percent signs.

<img src="assets/live-preview.gif" width="720" alt="An ASCII folding fan opens from a narrow bundle into a blue and lilac fan printed with Mount Fuji, a red sun, and pink plum blossoms.">

[View the unfolded fan at full resolution (1800 × 1296)](assets/unfolded.png)

## Run the Python animation

Moonlit Fan opens its own desktop window. Python calculates every fold and character, NumPy samples the painted paper, and pygame-ce draws the result. Use a desktop Python installation (Python 3.12 is a good choice). Download or clone this repository, open a terminal in its folder, and create the project environment once.

**macOS or Linux**

```sh
python3 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt
.venv/bin/python moonlit_fan.py
```

**Windows (PowerShell)**

```powershell
py -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\python.exe moonlit_fan.py
```

**VS Code** — after creating the environment and installing the requirements above, open the repository folder. Open `moonlit_fan.py` and press **F5**. The included launch configuration uses the project's `.venv`. For the editor's **Run Python File** button, install the recommended Python extension, use **Python: Select Interpreter** and choose that same environment.

| In the artwork window | What happens |
| --- | --- |
| On launch | The fan opens over 4.2 seconds and holds the final pose. |
| Space | Fold the fan back to its starting pose and play again. |
| Esc | Close the window. |

On macOS, the animation respects **Reduce Motion**. On any platform, add `--still` to the Python command to open on the finished fan.

## Inside the folds

Thirty paper faces pivot around a shared hinge. Each face carries a slice of the same print, so the snowy ridge and branches stay connected as the folds change angle. A 172-column by 78-row grid samples the resulting image. Slashes trace diagonal edges, digits fill the indigo slopes, and small punctuation marks catch the light on the paper.

[Explore the Python source](moonlit_fan.py) · [See how the artwork is drawn](HOW_IT_WORKS.md) · [View the flat print](assets/moon-print.png)
