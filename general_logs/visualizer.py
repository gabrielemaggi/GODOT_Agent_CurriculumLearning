import pandas as pd
import matplotlib.pyplot as plt
import numpy as np
import re

def parse_completion_times(dat_file_path):
    completion_times = []
    try:
        with open(dat_file_path, 'r') as file:
            time_value = 0
            completion_times.append(time_value)
            for line in file:
                match = re.search(r'Map \d+ completed in (\d+\.\d+) seconds', line)
                if match:
                    time_value += float(match.group(1))
                    completion_times.append(time_value)
    except FileNotFoundError:
        print(f"Error: File {dat_file_path} not found.")
        return []
    except Exception as e:
        print(f"Error parsing file: {e}")
        return []
    return completion_times

def plot_tensorboard_with_marks(csv_path, dat_path, time_column='Step', value_column='Value', wall_time_column='Wall time'):
    completion_times = parse_completion_times(dat_path)
    if not completion_times:
        print("No completion times found. Exiting.")
        return
    print(f"Found completion times: {completion_times}")
    try:
        df = pd.read_csv(csv_path)
    except FileNotFoundError:
        print(f"Error: CSV file {csv_path} not found.")
        return
    except Exception as e:
        print(f"Error reading CSV file: {e}")
        return
    required_columns = [time_column, value_column]
    if wall_time_column in df.columns:
        required_columns.append(wall_time_column)
    missing_columns = [col for col in required_columns if col not in df.columns]
    if missing_columns:
        raise ValueError(f"Columns {missing_columns} not found in CSV")
    df = df.sort_values(by=time_column).reset_index(drop=True)
    if wall_time_column in df.columns:
        df['RelativeTime'] = df[wall_time_column] - df[wall_time_column].iloc[0]
        time_for_plotting = 'RelativeTime'
        time_label = 'Time (seconds)'
    else:
        time_for_plotting = time_column
        time_label = time_column
        print("Warning: Wall time column not found. Using steps instead. Marks may not align correctly.")
    plt.figure(figsize=(12, 6))
    plt.plot(df[time_for_plotting], df[value_column], linewidth=1, label='Metric', color='blue')
    mark_style = 'ro'
    mark_label = 'Map Completion'
    for i, time in enumerate(completion_times):
        if time_for_plotting == 'RelativeTime':
            target_time = time
        else:
            time_per_step = df[time_for_plotting].max() / (completion_times[-1] if completion_times else 1)
            target_time = time * time_per_step
        closest_idx = np.argmin(np.abs(df[time_for_plotting] - target_time))
        closest_time = df[time_for_plotting].iloc[closest_idx]
        closest_value = df[value_column].iloc[closest_idx]
        plt.plot(closest_time, closest_value, mark_style, markersize=8,
                label=mark_label if i == 0 else "", alpha=0.7)
        plt.annotate(f'Map {i}\n({time:.1f}s)',
                    xy=(closest_time, closest_value),
                    xytext=(0, 15),
                    textcoords='offset points',
                    fontsize=8,
                    ha='center',
                    alpha=0.8,
                    bbox=dict(boxstyle='round,pad=0.3', facecolor='yellow', alpha=0.7))
    plt.xlabel(time_label)
    plt.ylabel(value_column)
    plt.yscale("log")
    plt.title('TensorBoard Metric with Map Completion Marks')
    plt.grid(True, alpha=0.3)
    plt.legend()
    summary_text = f"Total Maps: {len(completion_times)} | " \
                   f"Total Time: {completion_times[-1] if completion_times else 0:.1f}s"
    plt.figtext(0.5, 0.01, summary_text, wrap=True, horizontalalignment='center',
                fontsize=10, bbox={"facecolor": "orange", "alpha": 0.5, "pad": 5})
    plt.tight_layout()
    plt.show()

if __name__ == "__main__":
    csv_file = "/home/gabriele/Documents/UNI/Magistrale/ModelliSimulazione/Progetto/gym/general_logs/data_log/training_log_2025-07-29_22-52-38.csv"
    dat_file = "/home/gabriele/Documents/UNI/Magistrale/ModelliSimulazione/Progetto/gym/general_logs/run_logs/training_log_2025-07-29_22-52-38.dat"
    plot_tensorboard_with_marks(
        csv_path=csv_file,
        dat_path=dat_file,
        time_column='Step',
        value_column='Value',
        wall_time_column='Wall time'
    )
