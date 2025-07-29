import pandas as pd
import matplotlib.pyplot as plt
import numpy as np
import re

def parse_completion_times(dat_file_path):
    """
    Parse completion times from .dat log file.

    Parameters:
    dat_file_path (str): Path to the .dat file containing completion times

    Returns:
    list: List of cumulative completion times in seconds
    """
    completion_times = []

    try:
        with open(dat_file_path, 'r') as file:
            time_value = 0
            completion_times.append(time_value)
            for line in file:
                # Match lines like "Map X completed in Y.YY seconds."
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
    """
    Plot TensorBoard CSV data with marks at completion times from .dat file.

    Parameters:
    csv_path (str): Path to the exported TensorBoard CSV file
    dat_path (str): Path to the .dat file with completion times
    time_column (str): Name of column containing step information (default: 'Step')
    value_column (str): Name of column containing metric values (default: 'Value')
    wall_time_column (str): Name of column containing wall time information (default: 'Wall time')
    """
    # Parse completion times from .dat file
    completion_times = parse_completion_times(dat_path)

    if not completion_times:
        print("No completion times found. Exiting.")
        return

    print(f"Found completion times: {completion_times}")

    # Read the CSV data
    try:
        df = pd.read_csv(csv_path)
    except FileNotFoundError:
        print(f"Error: CSV file {csv_path} not found.")
        return
    except Exception as e:
        print(f"Error reading CSV file: {e}")
        return

    # Check if required columns exist
    required_columns = [time_column, value_column]
    if wall_time_column in df.columns:
        required_columns.append(wall_time_column)

    missing_columns = [col for col in required_columns if col not in df.columns]
    if missing_columns:
        raise ValueError(f"Columns {missing_columns} not found in CSV")

    # Sort by time column to ensure proper plotting
    df = df.sort_values(by=time_column).reset_index(drop=True)

    # Convert to relative time if wall time is available
    if wall_time_column in df.columns:
        # Convert wall time to relative time (seconds from start)
        df['RelativeTime'] = df[wall_time_column] - df[wall_time_column].iloc[0]
        time_for_plotting = 'RelativeTime'
        time_label = 'Time (seconds)'
    else:
        # Fallback to steps if no wall time available
        time_for_plotting = time_column
        time_label = time_column
        print("Warning: Wall time column not found. Using steps instead. Marks may not align correctly.")

    # Create the main plot
    plt.figure(figsize=(12, 6))
    plt.plot(df[time_for_plotting], df[value_column], linewidth=1, label='Metric', color='blue')

    # Add marks at completion times
    mark_style = 'ro'  # Red circles
    mark_label = 'Map Completion'

    for i, time in enumerate(completion_times):
        if time_for_plotting == 'RelativeTime':
            # Use actual time values
            target_time = time
        else:
            # Approximate mapping if we only have steps (not recommended)
            # This is a rough approximation - you might want to calibrate this
            time_per_step = df[time_for_plotting].max() / (completion_times[-1] if completion_times else 1)
            target_time = time * time_per_step

        # Find the closest point to the specified time
        closest_idx = np.argmin(np.abs(df[time_for_plotting] - target_time))
        closest_time = df[time_for_plotting].iloc[closest_idx]
        closest_value = df[value_column].iloc[closest_idx]

        # Plot the mark
        plt.plot(closest_time, closest_value, mark_style, markersize=8,
                label=mark_label if i == 0 else "", alpha=0.7)

        # Add annotation
        plt.annotate(f'Map {i}\n({time:.1f}s)',
                    xy=(closest_time, closest_value),
                    xytext=(0, 15),
                    textcoords='offset points',
                    fontsize=8,
                    ha='center',
                    alpha=0.8,
                    bbox=dict(boxstyle='round,pad=0.3', facecolor='yellow', alpha=0.7))

    # Customize the plot
    plt.xlabel(time_label)
    plt.ylabel(value_column)
    plt.yscale("log")
    plt.title('TensorBoard Metric with Map Completion Marks')
    plt.grid(True, alpha=0.3)
    plt.legend()

    # Add summary text
    summary_text = f"Total Maps: {len(completion_times)} | " \
                   f"Total Time: {completion_times[-1] if completion_times else 0:.1f}s"

    plt.figtext(0.5, 0.01, summary_text, wrap=True, horizontalalignment='center',
                fontsize=10, bbox={"facecolor": "orange", "alpha": 0.5, "pad": 5})

    # Show the plot
    plt.tight_layout()
    plt.show()

# Example usage
if __name__ == "__main__":
    # Specify your file paths
    csv_file = "/home/gabriele/Documents/UNI/Magistrale/ModelliSimulazione/Progetto/gym/general_logs/data_log/training_log_2025-07-29_22-52-38.csv"
    dat_file = "/home/gabriele/Documents/UNI/Magistrale/ModelliSimulazione/Progetto/gym/general_logs/run_logs/training_log_2025-07-29_22-52-38.dat"

    # Plot the data with completion marks
    plot_tensorboard_with_marks(
        csv_path=csv_file,
        dat_path=dat_file,
        time_column='Step',
        value_column='Value',
        wall_time_column='Wall time'  # TensorBoard CSV usually has this column
    )
