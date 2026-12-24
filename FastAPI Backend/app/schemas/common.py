from typing import Literal

from app.constants import BOWLING_ARMS, BOWLING_STYLES, LENGTH_OPTIONS, LINE_OPTIONS, OUTCOME_OPTIONS

BowlingStyle = Literal[BOWLING_STYLES]  # type: ignore[valid-type]
BowlingArm = Literal[BOWLING_ARMS]  # type: ignore[valid-type]
LineOption = Literal[LINE_OPTIONS]  # type: ignore[valid-type]
LengthOption = Literal[LENGTH_OPTIONS]  # type: ignore[valid-type]
OutcomeOption = Literal[OUTCOME_OPTIONS]  # type: ignore[valid-type]


