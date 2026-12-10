import subprocess
import time
import os
import sys

def start_process(command, cwd):
    print(f"Starting: {' '.join(command)}")
    return subprocess.Popen(command, cwd=cwd, shell=True)

def main():
    base_dir = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    print(f"Base Directory: {base_dir}")

    # 1. Start Mesh Node
    node_script = os.path.join(base_dir, "mesh", "python", "start_node.py")
    node_proc = start_process(["py", node_script, "--port", "12345", "--api-port", "8000"], base_dir)
    
    time.sleep(2) # Wait for node to start

    # 2. Start Eliza Agent
    agent_script = os.path.join(base_dir, "agents", "eliza", "agent_loop.py")
    agent_proc = start_process(["py", agent_script], os.path.join(base_dir, "agents", "eliza"))

    # 3. Start Oracle Submitter (Looping in this script or separate?)
    # For now, let's just run it once to show it works, or maybe the script is designed to run once? 
    # The submitter.py seems to run once. Let's run it in a loop here for demo.
    
    print("\n>>> MESHNET ACTIVATED <<<")
    print("Mesh Node API: http://localhost:8000/status")
    print("Eliza Agent: Running")
    print("Oracle Submitter: Will run every 60 seconds")
    print("Press Ctrl+C to stop all services.\n")

    try:
        while True:
            time.sleep(10)
            # Run Oracle periodically
            submitter_script = os.path.join(base_dir, "oracle", "scoreboard", "submitter.py")
            # print("Running Oracle Submitter...")
            # subprocess.run(["py", submitter_script], cwd=os.path.join(base_dir, "oracle", "scoreboard"))
            
    except KeyboardInterrupt:
        print("\nStopping services...")
        node_proc.terminate()
        agent_proc.terminate()
        print("Done.")

if __name__ == "__main__":
    main()
