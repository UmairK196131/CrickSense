"""Fixed option lists shared by the database models, schemas and calculations.

Keeping them in one place means the mobile app, the validation rules and the
scoring rules always use exactly the same spelling.
"""

BOWLING_STYLES = ("Fast", "Medium Fast", "Medium", "Spin")
BOWLING_ARMS = ("Right Arm", "Left Arm")

LINE_OPTIONS = ("Wide Outside Off", "Outside Off", "Off Stump", "Middle Stump", "Leg Stump", "Outside Leg")
LENGTH_OPTIONS = ("Yorker", "Full Length", "Good Length", "Short of Good Length", "Short Ball", "Bouncer")
OUTCOME_OPTIONS = ("Dot Ball", "Runs Scored", "Boundary", "Wicket", "Wide", "No Ball")

SESSION_ACTIVE = "active"
SESSION_COMPLETED = "completed"
SESSION_STATUSES = (SESSION_ACTIVE, SESSION_COMPLETED)

SPEED_MANUAL = "manual"          # the bowler typed the speed
SPEED_CALCULATED = "calculated"  # speed = distance / time x 3.6
SPEED_AI_TRACKED = "ai_tracked"  # extracted automatically from video ball tracking

VIDEO_EXTENSIONS = (".mp4", ".mov", ".3gp", ".mkv", ".webm", ".avi")
PHOTO_EXTENSIONS = (".jpg", ".jpeg", ".png", ".webp")
