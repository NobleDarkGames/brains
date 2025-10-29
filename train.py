#!/usr/bin/env python3
"""
Training Launcher for Godot RL Zombie AI
Manages GDRL server and Godot game synchronization
"""

import subprocess
import socket
import time
import signal
import sys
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


class TrainingLauncher:
    """Manages GDRL server and Godot game processes"""

    def __init__(self, config: Dict[str, Any]):
        self.config = config
        self.gdrl_process: Optional[subprocess.Popen] = None
        self.godot_process: Optional[subprocess.Popen] = None
        self.running = True
        self.last_marker_check = 0
        self.last_session_event = None

        # Session handling config
        self.restart_on_session_end = config.get('session', {}).get('restart_gdrl_on_end', False)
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

        training = self.config.get('training', {})
        port = training.get('port', 11008)
        speedup = training.get('speedup', 1)
        max_steps = training.get('max_episode_steps', 100000)
        viz = training.get('visualization', False)

        # Build GDRL command
        cmd = ['gdrl', '--env=gdrl', f'--speedup={speedup}', f'--max_episode_steps={max_steps}']

        if viz:
            cmd.append('--viz')

        self._print_status(f"Command: {' '.join(cmd)}", "info")
        self._print_status(f"Port: {port}", "info")
        self._print_status(f"Speed up: {speedup}x", "info")
        self._print_status(f"Max episode steps: {max_steps}", "info")

        try:
            # Start GDRL process
            self.gdrl_process = subprocess.Popen(
                cmd,
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                universal_newlines=True,
                bufsize=1
            )

            self._print_status("GDRL process started", "success")

            # Wait for port to be ready
            if not self.check_port_ready(port, timeout=30):
                self._print_status("GDRL server failed to start", "error")
                return False

            self._print_status("GDRL server is ready!", "success")
            return True

        except FileNotFoundError:
            self._print_status("Error: 'gdrl' command not found", "error")
            self._print_status("Make sure godot-rl is installed in your venv", "warning")
            return False
        except Exception as e:
            self._print_status(f"Failed to start GDRL: {e}", "error")
            return False

    def start_godot(self) -> bool:
        """Start Godot game"""
        self._print_header("Starting Godot")

        game = self.config.get('game', {})
        mode = game.get('mode', 'editor')
        scene = game.get('scene', 'res://scenes/game/multiplayer_fps_game.tscn')
        executable = game.get('executable', 'godot')

        # Build Godot command
        if mode == 'editor':
            cmd = [executable, '--editor', scene]
            self._print_status(f"Mode: Godot Editor", "info")
        elif mode == 'exported':
            cmd = [executable]
            self._print_status(f"Mode: Exported game", "info")
        else:  # headless
            cmd = [executable, '--headless', scene]
            self._print_status(f"Mode: Headless", "info")

        self._print_status(f"Scene: {scene}", "info")
        self._print_status(f"Command: {' '.join(cmd)}", "info")

        try:
            self.godot_process = subprocess.Popen(
                cmd,
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                universal_newlines=True,
                bufsize=1
            )

            self._print_status("Godot process started", "success")
            return True

        except FileNotFoundError:
            self._print_status(f"Error: '{executable}' command not found", "error")
            return False
        except Exception as e:
            self._print_status(f"Failed to start Godot: {e}", "error")
            return False

    def monitor_processes(self):
        """Monitor both processes and handle crashes"""
        self._print_header("Training Session Active")
        self._print_status("Press Ctrl+C to stop training", "info")
        if self.monitor_sessions:
            self._print_status("Monitoring game session boundaries", "info")
        if self.restart_on_session_end:
            self._print_status("GDRL will restart on session end", "warning")
        self._print_status("Monitoring processes...", "info")

        while self.running:
            time.sleep(2)

            # Check for session markers
            if self.monitor_sessions:
                self._check_session_markers()

            # Check GDRL process
            if self.gdrl_process and self.gdrl_process.poll() is not None:
                self._print_status("GDRL server has stopped", "error")
                self._handle_crash('GDRL')
                break

            # Check Godot process
            if self.godot_process and self.godot_process.poll() is not None:
                self._print_status("Godot process has stopped", "error")
                self._handle_crash('Godot')
                break

    def _check_session_markers(self):
        """Check for game session markers from Godot"""
        # Only check every 2 seconds to avoid excessive file I/O
        current_time = time.time()
        if current_time - self.last_marker_check < 2:
            return
        self.last_marker_check = current_time

        # Try to find marker file in Godot user:// directory
        # Typical paths: ~/.local/share/godot/app_userdata/[project_name]/
        marker_paths = [
            Path.home() / ".local/share/godot/app_userdata/brains/training_marker.json",
            Path("training_marker.json"),  # Fallback to current directory
        ]

        marker_file = None
        for path in marker_paths:
            if path.exists():
                marker_file = path
                break

        if not marker_file:
            return  # No marker file found yet

        try:
            with open(marker_file, 'r') as f:
                marker_data = json.load(f)

            event = marker_data.get('event')
            timestamp = marker_data.get('timestamp')

            # Avoid processing the same event twice
            if event == self.last_session_event:
                return

            self.last_session_event = event

            if event == 'session_start':
                self._handle_session_start(marker_data)
            elif event == 'session_end':
                self._handle_session_end(marker_data)
            elif event == 'checkpoint_request':
                self._handle_checkpoint_request(marker_data)

        except (json.JSONDecodeError, IOError):
            pass  # Ignore malformed or inaccessible marker files

    def _handle_session_start(self, marker_data: Dict):
        """Handle game session start"""
        self._print_status("Game session started", "success")

    def _handle_session_end(self, marker_data: Dict):
        """Handle game session end"""
        self._print_status("Game session ended", "warning")

        # Show session results if available
        results = marker_data.get('data', [])
        if results:
            self._print_status(f"Session completed with {len(results)} players", "info")

        # Optionally restart GDRL
        if self.restart_on_session_end:
            self._print_status("Restarting GDRL server for new session...", "warning")
            self._restart_gdrl()

    def _handle_checkpoint_request(self, marker_data: Dict):
        """Handle checkpoint save request"""
        self._print_status("Checkpoint requested by game", "info")
        # GDRL typically handles checkpoints automatically
        # This is just for logging/awareness

    def _restart_gdrl(self):
        """Restart GDRL server without stopping Godot"""
        # Stop current GDRL
        if self.gdrl_process:
            self._print_status("Stopping GDRL server...", "info")
            try:
                self.gdrl_process.terminate()
                self.gdrl_process.wait(timeout=5)
            except subprocess.TimeoutExpired:
                self.gdrl_process.kill()
            self._print_status("GDRL server stopped", "success")

        # Wait a moment
        time.sleep(2)

        # Restart GDRL
        if self.start_gdrl():
            self._print_status("GDRL server restarted successfully", "success")
        else:
            self._print_status("Failed to restart GDRL server", "error")
            self.running = False

    def _handle_crash(self, process_name: str):
        """Handle process crash with user prompt"""
        self._print_header(f"{process_name} Process Stopped")

        # Show last output if available
        if process_name == 'GDRL' and self.gdrl_process:
            returncode = self.gdrl_process.returncode
            self._print_status(f"Exit code: {returncode}", "error")
        elif process_name == 'Godot' and self.godot_process:
            returncode = self.godot_process.returncode
            self._print_status(f"Exit code: {returncode}", "error")

        # Prompt user
        print(f"\n{Color.YELLOW}What would you like to do?{Color.END}")
        print(f"  {Color.BOLD}1{Color.END} - Restart both processes")
        print(f"  {Color.BOLD}2{Color.END} - Stop everything and exit")
        print(f"  {Color.BOLD}3{Color.END} - View logs (not implemented)")

        while True:
            try:
                choice = input(f"\n{Color.BOLD}Choice [1-2]:{Color.END} ").strip()
                if choice == '1':
                    self._print_status("Restarting processes...", "info")
                    self.shutdown(silent=True)
                    time.sleep(2)
                    self.run()
                    break
                elif choice == '2':
                    self._print_status("Shutting down...", "info")
                    self.shutdown()
                    break
                elif choice == '3':
                    self._print_status("Log viewing not yet implemented", "warning")
                    continue
                else:
                    print(f"{Color.RED}Invalid choice. Please enter 1 or 2.{Color.END}")
            except (EOFError, KeyboardInterrupt):
                print()
                self._print_status("Shutting down...", "info")
                self.shutdown()
                break

    def shutdown(self, silent: bool = False):
        """Gracefully shutdown both processes"""
        if not silent:
            self._print_header("Shutting Down")

        self.running = False

        # Stop Godot
        if self.godot_process:
            if not silent:
                self._print_status("Stopping Godot...", "info")
            try:
                self.godot_process.terminate()
                self.godot_process.wait(timeout=5)
            except subprocess.TimeoutExpired:
                if not silent:
                    self._print_status("Force killing Godot...", "warning")
                self.godot_process.kill()
            if not silent:
                self._print_status("Godot stopped", "success")

        # Stop GDRL
        if self.gdrl_process:
            if not silent:
                self._print_status("Stopping GDRL server...", "info")
            try:
                self.gdrl_process.terminate()
                self.gdrl_process.wait(timeout=5)
            except subprocess.TimeoutExpired:
                if not silent:
                    self._print_status("Force killing GDRL...", "warning")
                self.gdrl_process.kill()
            if not silent:
                self._print_status("GDRL server stopped", "success")

        if not silent:
            self._print_status("Shutdown complete", "success")

    def run(self):
        """Main execution flow"""
        self._print_header("Godot RL Training Launcher")

        # Start GDRL server
        if not self.start_gdrl():
            self._print_status("Failed to start GDRL server", "error")
            return False

        # Give GDRL a moment to fully initialize
        time.sleep(1)

        # Start Godot
        if not self.start_godot():
            self._print_status("Failed to start Godot", "error")
            self.shutdown()
            return False

        # Monitor processes
        self.monitor_processes()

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
                'max_episode_steps': 100000,
                'visualization': False
            },
            'game': {
                'mode': 'editor',  # 'editor', 'exported', or 'headless'
                'scene': 'res://scenes/game/multiplayer_fps_game.tscn',
                'executable': 'godot'
            },
            'session': {
                'monitor_sessions': True,  # Monitor game session start/end events
                'restart_gdrl_on_end': False  # Restart GDRL when game session ends
            }
        }


def main():
    """Main entry point"""
    parser = argparse.ArgumentParser(
        description='Launch GDRL server and Godot for training',
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
Examples:
  python train.py                     # Use config file or defaults
  python train.py --config train.json # Use specific config file
  python train.py --editor            # Force Godot Editor mode
  python train.py --exported          # Force exported game mode
  python train.py --speedup 8         # Override speedup setting
        """
    )

    parser.add_argument(
        '--config', '-c',
        type=Path,
        default=Path('training_config.json'),
        help='Path to training configuration file (default: training_config.json)'
    )

    parser.add_argument(
        '--editor',
        action='store_true',
        help='Launch Godot in editor mode'
    )

    parser.add_argument(
        '--exported',
        action='store_true',
        help='Launch exported game executable'
    )

    parser.add_argument(
        '--headless',
        action='store_true',
        help='Launch Godot in headless mode'
    )

    parser.add_argument(
        '--speedup',
        type=int,
        help='Override training speedup multiplier'
    )

    parser.add_argument(
        '--scene',
        type=str,
        help='Override scene path'
    )

    args = parser.parse_args()

    # Load configuration
    config = load_config(args.config)

    # Apply command-line overrides
    if args.editor:
        config['game']['mode'] = 'editor'
    elif args.exported:
        config['game']['mode'] = 'exported'
    elif args.headless:
        config['game']['mode'] = 'headless'

    if args.speedup:
        config['training']['speedup'] = args.speedup

    if args.scene:
        config['game']['scene'] = args.scene

    # Create and run launcher
    launcher = TrainingLauncher(config)
    launcher.run()


if __name__ == '__main__':
    main()
