extends Node

# File contenente le costanti del progetto per migliorarne il controllo

# costanti che definiscono il reward
const REWARD_TARGET = 100
const REWARD_CHK = 20
const TICK_REWARD = -0.001
const WALL_SEE_REW = -0.001
const REWARD_HIT_OBS = -10

const MAX_STEPS_REW = -50

# Costanti di settaggio
const STEP_WITHOUT_REWARD = 2000
const MAX_STEPS_AGENT = 5000
const LEVEL_BATCH_SIZE = 1
const WALL_DIST_PUNISHMENT = 0.80
const CHANGE_MAP = 50000
