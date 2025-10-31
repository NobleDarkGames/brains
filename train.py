#!/usr/bin/env python3
"""
GDRL Server Manager for Godot RL Training
Manages GDRL server while you keep Godot Editor running manually
"""

import subprocess
import socket
import time
import signal
import sys
import os
import json
import argparse
from pathlib import Path
from typing import Optional, Dict, Any


class Color:
    """ANSI color codes for terminal output"""
    BLUE = '\033[94m'
    GREEN = '\033[92m'
    YELLOW = '\033[93m'
    RED = '\033[91m'
    BOLD = '\033[1m'
    END = '\033[0m'


class GDRLManager:
    """Manages GDRL server process and monitors game session boundaries"""

    def __init__(self, config: Dict[str, Any]):
        self.config = config
        self.gdrl_process: Optional[subprocess.Popen] = None
        self.running = True
        self.last_marker_check = 0
        self.last_processed_timestamp: float = 0.0
        self.game_session_active = False

        # Session tracking for sync with Godot
        self.current_session_id: Optional[str] = None
        self.godot_pid: Optional[int] = None

        # Session handling config
        self.restart_on_session_end = config.get('session', {}).get('restart_gdrl_on_end', True)
        self.monitor_sessions = config.get('session', {}).get('monitor_sessions', True)

        # Register signal handlers for graceful shutdown
        signal.signal(signal.SIGINT, self._signal_handler)
        signal.signal(signal.SIGTERM, self._signal_handler)

    def _signal_handler(self, sig, frame):
        """Handle Ctrl+C and SIGTERM gracefully"""
        print(f"\n{Color.YELLOW}⚠ Received shutdown signal...{Color.END}")
        self.shutdown()
        sys.exit(0)

    def _print_header(self, message: str):
        """Print colored header message"""
        print(f"\n{Color.BOLD}{Color.BLUE}{'='*60}{Color.END}")
        print(f"{Color.BOLD}{Color.BLUE}{message}{Color.END}")
        print(f"{Color.BOLD}{Color.BLUE}{'='*60}{Color.END}\n")

    def _print_status(self, message: str, status: str = "info"):
        """Print colored status message"""
        colors = {
            "info": Color.BLUE,
            "success": Color.GREEN,
            "warning": Color.YELLOW,
            "error": Color.RED
        }
        color = colors.get(status, Color.BLUE)
        symbols = {
            "info": "ℹ",
            "success": "✓",
            "warning": "⚠",
            "error": "✗"
        }
        symbol = symbols.get(status, "•")
        print(f"{color}{symbol} {message}{Color.END}")

    def check_port_ready(self, port: int, timeout: float = 30.0) -> bool:
        """
        Check if a port is accepting connections
        Returns True when server is ready, False on timeout
        """
        self._print_status(f"Waiting for port {port} to be ready...", "info")
        start_time = time.time()

        while time.time() - start_time < timeout:
            try:
                sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
                sock.settimeout(1)
                result = sock.connect_ex(('127.0.0.1', port))
                sock.close()

                if result == 0:
                    self._print_status(f"Port {port} is ready!", "success")
                    return True
            except socket.error:
                pass

            time.sleep(0.5)

        self._print_status(f"Timeout waiting for port {port}", "error")
        return False

    def start_gdrl(self) -> bool:
        """Start GDRL server"""
        self._print_header("Starting GDRL Server")

        # Clear marker file to prevent reading stale events
        self._initialize_marker_file()

        training = self.config.get('training', {})
        port = training.get('port', 11008)
        speedup = training.get('speedup', 1)
        max_steps = training.get('max_episode_steps', 100000)
        viz = training.get('visualization', False)

        # Use custom SB3 training script instead of deprecated gdrl command
        venv_python = Path('.venv/bin/python')
        sb3_script = Path('sb3_train.py')

        if venv_python.exists():
            python_cmd = str(venv_python.absolute())
            self._print_status(f"Using venv python: {python_cmd}", "info")
        else:
            python_cmd = 'python3'
            self._print_status("Using system python3", "info")

        if not sb3_script.exists():
            self._print_status("sb3_train.py not found in project directory", "error")
            return False

        # Build SB3 training command with --timesteps parameter
        cmd = [python_cmd, str(sb3_script.absolute()), f'--speedup={speedup}', f'--timesteps={max_steps}']

        if viz:
            cmd.append('--viz')

        self._print_status(f"Command: {' '.join(cmd)}", "info")
        self._print_status(f"Port: {port}", "info")
        self._print_status(f"Speed up: {speedup}x", "info")
        self._print_status(f"Max episode steps: {max_steps}", "info")

        try:
            # Start GDRL process - let output go to terminal
            self._print_status("Starting GDRL process...", "info")
            self.gdrl_process = subprocess.Popen(
                cmd,
                # Let stdout show in terminal, capture stderr to check for TimeoutErrors
                stdout=None,
                stderr=subprocess.PIPE,
                text=True
            )

            self._print_status("GDRL process started (PID: {})".format(self.gdrl_process.pid), "success")

            # Give it a moment to start
            time.sleep(2)

            # Check if it crashed immediately
            if self.gdrl_process.poll() is not None:
                self._print_status("GDRL process exited immediately!", "error")
                self._print_status(f"Exit code: {self.gdrl_process.returncode}", "error")
                self._print_status("Check GDRL output above for errors", "warning")
                return False

            # GDRL is now waiting for Godot to connect
            self._print_status("GDRL server started - waiting for Godot connection", "success")
            return True

        except FileNotFoundError:
            self._print_status("Error: 'gdrl' command not found", "error")
            self._print_status("Make sure godot-rl is installed", "warning")
            self._print_status("Install: source .venv/bin/activate && pip install godot-rl", "info")
            self._print_status("Or check if .venv/bin/gdrl exists", "info")
            return False
        except Exception as e:
            self._print_status(f"Failed to start GDRL: {e}", "error")
            return False

    def monitor_process(self):
        """Monitor GDRL process and game session boundaries"""
        self._print_header("GDRL Server Running")
        self._print_status("Keep your Godot Editor running", "info")
        self._print_status("Start your game scene to begin training", "info")

        if self.monitor_sessions:
            self._print_status("Monitoring game session boundaries", "info")
        if self.restart_on_session_end:
            self._print_status("GDRL will restart on session end", "warning")

        self._print_status("Press Ctrl+C to stop GDRL server", "info")

        while self.running:
            time.sleep(2)

            # Check for session markers
            if self.monitor_sessions:
                self._check_session_markers()

            # Check GDRL process
            if self.gdrl_process and self.gdrl_process.poll() is not None:
                self._print_status("GDRL server has stopped unexpectedly", "error")
                self._handle_crash()
                break

    def _check_session_markers(self):
        """Check for game session markers from Godot"""
        current_time = time.time()
        if current_time - self.last_marker_check < 2:
            return
        self.last_marker_check = current_time

        # Try to find marker file in Godot user:// directory
        marker_paths = [
            Path.home() / ".local/share/godot/app_userdata/brains/training_marker.json",
            Path("training_marker.json"),
        ]

        marker_file = None
        for path in marker_paths:
            if path.exists():
                marker_file = path
                break

        if not marker_file:
            return

        try:
            with open(marker_file, 'r') as f:
                marker_data = json.load(f)

            # Validate event before processing
            if not self._validate_event(marker_data):
                return

            event = marker_data.get('event')
            event_timestamp = marker_data.get('timestamp', 0)

            # Avoid processing the same event twice by comparing timestamps
            # This allows multiple game sessions (session_start/end) within same Godot instance
            if event_timestamp <= self.last_processed_timestamp:
                return

            self.last_processed_timestamp = event_timestamp

            if event == 'godot_ready':
                self._handle_godot_ready(marker_data)
            elif event == 'session_start':
                self._handle_session_start(marker_data)
            elif event == 'session_end':
                self._handle_session_end(marker_data)
            elif event == 'checkpoint_request':
                self._handle_checkpoint_request(marker_data)

        except (json.JSONDecodeError, IOError):
            pass

    def _initialize_marker_file(self):
        """Initialize marker file on GDRL startup to clear stale events"""
        marker_paths = [
            Path.home() / ".local/share/godot/app_userdata/brains/training_marker.json",
            Path("training_marker.json"),
        ]

        # Find marker file location
        for path in marker_paths:
            if path.parent.exists():
                marker_path = path
                break
        else:
            # Default to local directory
            marker_path = Path("training_marker.json")

        try:
            # Write initial state
            init_data = {
                "event": "gdrl_starting",
                "timestamp": time.time(),
                "time_readable": time.strftime("%Y-%m-%d %H:%M:%S"),
                "message": "GDRL server starting, waiting for Godot..."
            }

            with open(marker_path, 'w') as f:
                json.dump(init_data, f, indent=2)

            self._print_status(f"Marker file initialized: {marker_path}", "info")
        except IOError as e:
            self._print_status(f"Warning: Could not initialize marker file: {e}", "warning")

    def _validate_event(self, marker_data: Dict) -> bool:
        """
        Validate event before processing.
        Returns True if event is valid, False if it should be ignored.
        """
        # Check for required fields
        if 'event' not in marker_data or 'timestamp' not in marker_data:
            return False

        # Check event age (reject events older than 30 seconds)
        event_timestamp = marker_data.get('timestamp', 0)
        age = time.time() - event_timestamp
        if age > 30:
            return False

        # For events with session_id, validate it matches current session
        # (except for godot_ready which establishes the session)
        event_session_id = marker_data.get('session_id')
        if event_session_id and marker_data.get('event') != 'godot_ready':
            if self.current_session_id and event_session_id != self.current_session_id:
                # Event from old session, ignore it
                return False

        return True

    def _handle_godot_ready(self, marker_data: Dict):
        """Handle Godot ready event - establishes new session"""
        new_session_id = marker_data.get('session_id')
        new_godot_pid = marker_data.get('godot_pid')

        if not new_session_id:
            self._print_status("Received godot_ready without session_id", "warning")
            return

        # Check if this is a new Godot instance
        if self.current_session_id and new_session_id != self.current_session_id:
            self._print_status(
                f"New Godot instance detected (session {new_session_id[:8]}...)",
                "warning"
            )
            self._print_status("Old session: " + (self.current_session_id[:8] if self.current_session_id else "none"), "info")

            # Restart GDRL for new Godot instance
            if self.restart_on_session_end:
                self._print_status("Restarting GDRL for new Godot instance...", "warning")
                self._restart_gdrl()
                # After restart, update session tracking
                self.current_session_id = new_session_id
                self.godot_pid = new_godot_pid
                self._write_gdrl_ready()
                return

        # First connection or same session
        self.current_session_id = new_session_id
        self.godot_pid = new_godot_pid

        self._print_status(f"Godot connected (PID: {self.godot_pid}, session: {new_session_id[:8]}...)", "success")

        # Write response
        self._write_gdrl_ready()

    def _write_gdrl_ready(self):
        """Write gdrl_ready marker to acknowledge Godot connection"""
        marker_paths = [
            Path.home() / ".local/share/godot/app_userdata/brains/training_marker.json",
            Path("training_marker.json"),
        ]

        marker_path = None
        for path in marker_paths:
            if path.exists():
                marker_path = path
                break

        if not marker_path:
            return

        try:
            ready_data = {
                "event": "gdrl_ready",
                "timestamp": time.time(),
                "time_readable": time.strftime("%Y-%m-%d %H:%M:%S"),
                "session_id": self.current_session_id,
                "gdrl_pid": os.getpid(),
                "data": {
                    "gdrl_pid": os.getpid(),
                }
            }

            with open(marker_path, 'w') as f:
                json.dump(ready_data, f, indent=2)

        except IOError:
            pass

    def _check_process_alive(self, pid: int) -> bool:
        """Check if a process with given PID is still running"""
        if not pid:
            return False

        try:
            # Sending signal 0 checks if process exists without affecting it
            os.kill(pid, 0)
            return True
        except OSError:
            return False

    def _handle_session_start(self, marker_data: Dict):
        """Handle game session start"""
        self.game_session_active = True
        self._print_status("Game session started - zombies training!", "success")

    def _handle_session_end(self, marker_data: Dict):
        """Handle game session end"""
        self.game_session_active = False
        self._print_status("Game session ended", "warning")

        # Show session results if available
        results = marker_data.get('data', [])
        if results:
            self._print_status(f"Session completed with {len(results)} players", "info")
            # Show top score
            if results:
                top_player = results[0]
                self._print_status(
                    f"Winner: {top_player['player_name']} with {top_player['score']:.0f} points",
                    "success"
                )

        # Optionally restart GDRL
        if self.restart_on_session_end:
            self._print_status("Restarting GDRL server for new session...", "warning")
            self._restart_gdrl()
        else:
            self._print_status("GDRL continues running - start another game session", "info")

    def _handle_checkpoint_request(self, marker_data: Dict):
        """Handle checkpoint save request"""
        self._print_status("Checkpoint requested by game", "info")

    def _restart_gdrl(self):
        """Restart GDRL server"""
        # Stop current GDRL
        if self.gdrl_process:
            self._print_status("Stopping GDRL server...", "info")
            try:
                self.gdrl_process.terminate()
                self.gdrl_process.wait(timeout=5)
            except subprocess.TimeoutExpired:
                self.gdrl_process.kill()
            self._print_status("GDRL server stopped", "success")

        # Reset timestamp tracking to allow processing new events after restart
        self.last_processed_timestamp = 0.0

        # Wait a moment
        time.sleep(2)

        # Restart GDRL
        if self.start_gdrl():
            self._print_status("GDRL server restarted - ready for next session", "success")
        else:
            self._print_status("Failed to restart GDRL server", "error")
            self.running = False

    def _handle_crash(self):
        """Handle GDRL crash with user prompt (or auto-restart on TimeoutError)"""
        self._print_header("GDRL Server Stopped")

        if self.gdrl_process:
            returncode = self.gdrl_process.returncode
            self._print_status(f"Exit code: {returncode}", "error")

            # Check stderr for TimeoutError
            is_timeout_error = False
            try:
                if self.gdrl_process.stderr:
                    stderr_output = self.gdrl_process.stderr.read()
                    if stderr_output:
                        # Print the error for visibility
                        print(stderr_output)
                        if "TimeoutError" in stderr_output:
                            is_timeout_error = True
                            self._print_status("TimeoutError detected - auto-restarting GDRL...", "warning")
            except Exception:
                pass

            # Auto-restart on TimeoutError
            if is_timeout_error:
                if self.start_gdrl():
                    self.monitor_process()
                return

        print(f"\n{Color.YELLOW}What would you like to do?{Color.END}")
        print(f"  {Color.BOLD}1{Color.END} - Restart GDRL server")
        print(f"  {Color.BOLD}2{Color.END} - Exit")

        while True:
            try:
                choice = input(f"\n{Color.BOLD}Choice [1-2]:{Color.END} ").strip()
                if choice == '1':
                    self._print_status("Restarting GDRL server...", "info")
                    if self.start_gdrl():
                        self.monitor_process()
                    break
                elif choice == '2':
                    self._print_status("Exiting...", "info")
                    self.shutdown()
                    break
                else:
                    print(f"{Color.RED}Invalid choice. Please enter 1 or 2.{Color.END}")
            except (EOFError, KeyboardInterrupt):
                print()
                self._print_status("Exiting...", "info")
                self.shutdown()
                break

    def shutdown(self):
        """Gracefully shutdown GDRL process"""
        self._print_header("Shutting Down")
        self.running = False

        if self.gdrl_process:
            self._print_status("Stopping GDRL server...", "info")
            try:
                self.gdrl_process.terminate()
                self.gdrl_process.wait(timeout=5)
            except subprocess.TimeoutExpired:
                self._print_status("Force killing GDRL...", "warning")
                self.gdrl_process.kill()
            self._print_status("GDRL server stopped", "success")

        self._print_status("You can now close Godot Editor if desired", "info")
        self._print_status("Shutdown complete", "success")

    def run(self):
        """Main execution flow"""
        self._print_header("GDRL Server Manager")
        self._print_status("This script manages GDRL while you control Godot Editor", "info")

        # Start GDRL server
        if not self.start_gdrl():
            self._print_status("Failed to start GDRL server", "error")
            return False

        # Monitor GDRL process
        self.monitor_process()

        return True


def load_config(config_path: Path) -> Dict[str, Any]:
    """Load training configuration from JSON file"""
    if config_path.exists():
        with open(config_path, 'r') as f:
            return json.load(f)
    else:
        # Default configuration
        return {
            'training': {
                'port': 11008,
                'speedup': 1,
                'max_episode_steps': 10000000,
                'visualization': False
            },
            'session': {
                'monitor_sessions': True,
                'restart_gdrl_on_end': True  # Default to restarting on session end
            }
        }


def main():
    """Main entry point"""
    parser = argparse.ArgumentParser(
        description='Manage GDRL server for Godot RL training',
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
Workflow:
  1. Run this script: python train.py
  2. Open Godot Editor manually
  3. Play your game scene to start training
  4. GDRL restarts automatically on session end (configurable)
  5. Press Ctrl+C here to stop GDRL server

Examples:
  python train.py                     # Use config file or defaults
  python train.py --config train.json # Use specific config file
  python train.py --speedup 8         # Override speedup setting
  python train.py --no-restart        # Don't restart GDRL on session end
        """
    )

    parser.add_argument(
        '--config', '-c',
        type=Path,
        default=Path('training_config.json'),
        help='Path to training configuration file (default: training_config.json)'
    )

    parser.add_argument(
        '--speedup',
        type=int,
        help='Override training speedup multiplier'
    )

    parser.add_argument(
        '--no-restart',
        action='store_true',
        help='Do not restart GDRL on session end'
    )

    parser.add_argument(
        '--no-monitor',
        action='store_true',
        help='Do not monitor session boundaries'
    )

    args = parser.parse_args()

    # Load configuration
    config = load_config(args.config)

    # Apply command-line overrides
    if args.speedup:
        config['training']['speedup'] = args.speedup

    if args.no_restart:
        config['session']['restart_gdrl_on_end'] = False

    if args.no_monitor:
        config['session']['monitor_sessions'] = False

    # Create and run manager
    manager = GDRLManager(config)
    manager.run()


if __name__ == '__main__':
    main()
