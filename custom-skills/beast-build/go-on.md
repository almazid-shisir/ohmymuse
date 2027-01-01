Go on with the build of the user's projects. This text comes from the hook `ohmymuse-keep-going` or from an hourly job, and the user is most likely away.

1. In the first run of an hourly job, run `~/workspace/bin/websites.sh` before anything else.
   Then run `~/workspace/bin/ready.sh`. Its lines that start with `UNFINISHED:` name the projects to go on with. When there is no such line, end this run as done.
2. Load the `beast-build` skill. For each of these projects run `~/workspace/bin/next.py <project>` and start every subagent it prints. Go on with the loop in part 2 of the skill for as long as this run lasts.
3. When the script says that others are at work or that only the user can go on, end this run as done. That is a good end, and not a failure.
4. When this run cannot start subagents, end it with exactly this message for the main chat: `Go on with <project>: load beast-build, run ~/workspace/bin/next.py <project>, and start the agents it prints.`
