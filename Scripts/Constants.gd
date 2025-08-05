extends Node

# File contenente le costanti del progetto per migliorarne il controllo
const AGENT_NUMBER_TRAIN = 20
const TEST_AGENTS = 20

const MEAN_SUCCESS = 30
const RAY_LENGTH = 30
const RAND_OFFSET_SPAWN = 5.0


const LOG_SAVE_PATH = "res://general_logs/run_logs/" 

# costanti che definiscono il reward
const REWARD_TARGET = 1
const REWARD_CHK = 0.1
const TICK_REWARD = -0.0001
const WALL_SEE_REW = -0.001
const REWARD_HIT_OBS = -0.5
const PROGRESS_DOPA = 0.005
const MAX_STEPS_REW = -1

const WALL_DIST_PUNISHMENT = 0.75


# Costanti di settaggio
const STEP_WITHOUT_REWARD = 5000
const MAX_STEPS_AGENT = 8000


const TEST_TICKS = 51000

const CHANGE_MAP = 50000
const LEVEL_Y_BATCH_POSITION = 60

# Durata dell'ultimo livello
const LAST_LEVEL_TICKS = 80000
