# /// script
# requires-python = ">=3.10"
# dependencies = [
#     "PyYAML",
# ]
# ///

import os
import sys
import json
import yaml
import subprocess
import argparse
from pathlib import Path

def run_command(cmd):
    try:
        result = subprocess.run(cmd, shell=True, capture_output=True, text=True, timeout=10)
        return result.stdout.strip()
    except subprocess.SubprocessError:
        return ""

def list_models():
    out = run_command("opencode models")
    if not out:
        return []
    models = []
    for line in out.splitlines():
        if line and "/" in line:
            models.append(line.strip())
    return models

def list_mcps():
    out = run_command("opencode mcp list")
    if not out:
        return []
    mcps = []
    for line in out.splitlines():
        line = line.strip()
        # Typical output: "●  ✓ pencil connected" or "●  ✗ pencil disconnected"
        if "●" in line:
            parts = line.split("●")[1].strip().split()
            # parts[0] is usually the check/cross icon, parts[1] is the name
            if len(parts) >= 2:
                mcps.append(parts[1])
    return mcps

def list_agents():
    out = run_command("opencode agent list")
    if not out:
        return []
    agents = []
    for line in out.splitlines():
        line = line.strip()
        # Look for lines like "build (primary)"
        if line and "(" in line and line.endswith(")"):
            name = line.split("(")[0].strip()
            if name and " " not in name:
                agents.append(name)
    return agents

def discover():
    data = {
        "models": list_models(),
        "mcps": list_mcps(),
        "agents": list_agents()
    }
    print(json.dumps(data, indent=2))

def validate_agent(file_path):
    path = Path(file_path)
    if not path.exists():
        print(f"FAIL: File '{file_path}' does not exist.")
        sys.exit(1)
        
    try:
        content = path.read_text(encoding='utf-8')
    except Exception as e:
        print(f"FAIL: Could not read file '{file_path}': {e}")
        sys.exit(1)
        
    if not content.startswith("---"):
        print("FAIL: File must start with YAML frontmatter (---)")
        sys.exit(1)
        
    parts = content.split("---", 2)
    if len(parts) < 3:
        print("FAIL: Invalid YAML frontmatter boundaries.")
        sys.exit(1)
        
    yaml_text = parts[1]
    markdown_body = parts[2]
    
    try:
        data = yaml.safe_load(yaml_text)
    except yaml.YAMLError as e:
        print(f"FAIL: Could not parse YAML frontmatter: {e}")
        sys.exit(1)
        
    if not isinstance(data, dict):
        print("FAIL: YAML frontmatter must be a key-value mapping.")
        sys.exit(1)
        
    errors = []
    
    # name is not strictly required in frontmatter for agents (filename is used), but if present, no strict regex checking required like skills, just a valid identifier.
    
    if 'description' not in data:
        errors.append("'description' is missing. It is required.")
    else:
        desc = data['description']
        if not isinstance(desc, str):
            errors.append("'description' must be a string.")
        elif len(desc) < 1 or len(desc) > 1024:
            errors.append("'description' length must be between 1 and 1024 characters.")
            
    if 'mode' in data:
        mode = data['mode']
        if mode not in ['primary', 'subagent', 'all']:
            errors.append("'mode' must be one of: primary, subagent, all.")
            
    if 'temperature' in data:
        temp = data['temperature']
        if not isinstance(temp, (int, float)) or not (0.0 <= temp <= 1.0):
            errors.append("'temperature' must be a number between 0.0 and 1.0.")
            
    if 'top_p' in data:
        top_p = data['top_p']
        if not isinstance(top_p, (int, float)) or not (0.0 <= top_p <= 1.0):
            errors.append("'top_p' must be a number between 0.0 and 1.0.")
            
    if 'tools' in data:
        if not isinstance(data['tools'], dict):
            errors.append("'tools' must be a mapping (dictionary).")
        else:
            for k, v in data['tools'].items():
                if not isinstance(v, bool):
                    errors.append(f"'tools.{k}' must be a boolean.")
                    
    if 'permission' in data:
        if not isinstance(data['permission'], dict):
            errors.append("'permission' must be a mapping (dictionary).")
        else:
            for k, v in data['permission'].items():
                if isinstance(v, str):
                    if v not in ['allow', 'ask', 'deny']:
                        errors.append(f"'permission.{k}' must be 'allow', 'ask', or 'deny'.")
                elif isinstance(v, dict):
                    # Granular
                    for gk, gv in v.items():
                        if gv not in ['allow', 'ask', 'deny']:
                            errors.append(f"Granular permission '{k}.{gk}' must be 'allow', 'ask', or 'deny'.")
                else:
                    errors.append(f"'permission.{k}' must be a string or a granular mapping.")
                    
    if errors:
        print("FAIL: The agent configuration has errors:")
        for e in errors:
            print(f" - {e}")
        sys.exit(1)
        
    print(f"PASS: '{file_path}' is a valid OpenCode agent configuration.")
    sys.exit(0)

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Validate OpenCode agent config or discover environment info.")
    parser.add_argument("file", nargs="?", help="Path to the agent markdown file to validate.")
    parser.add_argument("--discover", action="store_true", help="Print discovered models, mcps, and agents as JSON.")
    args = parser.parse_args()

    if args.discover:
        discover()
    elif args.file:
        validate_agent(args.file)
    else:
        parser.print_help()