# ohmymuse

[English](README.md) · **বাংলা** · [ব্যবহারের গাইড](docs/guide.bn.md)

আপনি আর Claude মিলে ঠিক করেন কী বানাতে হবে। Muse সেটা নিজে নিজে বানায় আর পরীক্ষা করে। প্রতিটা অংশের শেষ বিচার করে GitHub।

Muse মানে Meta-র muse.ai-এর এজেন্ট। এই রিপো তার কম্পিউটার সাজায়, আর একটা `SPEC.md` থেকে পুরো প্রজেক্ট শেষ হওয়া পর্যন্ত তাকে চালায়।

> **এখনকার অবস্থা:** কিটটা GitHub-এর কম্পিউটারে পরীক্ষা করা। আসল Muse-এ এখনো চলেনি। বিস্তারিত [নিচে](#কী-পরীক্ষা-হয়েছে-কী-হয়নি)।

## কীভাবে ব্যবহার করবেন

আইডিয়া থেকে শেষ প্রোডাক্ট পর্যন্ত ধাপে ধাপে, কৌশলসহ: [ব্যবহারের গাইড](docs/guide.bn.md)।

1. **Claude-এ স্কিলটা বসান, একবারই।** [muse-architect.zip](claude-skill/muse-architect.zip) ডাউনলোড করুন। তারপর [claude.ai/plugins](https://claude.ai/plugins) → Add → Upload plugin। পাশের মেনুতে Plugins-এর বদলে Customize থাকলে: Skills → + → Create skill → Upload a skill। Claude-এর Settings → Capabilities-এ "Code execution and file creation" চালু থাকতে হবে। নতুন চেহারায় এটার নাম "Create and edit files"।
2. **Claude-এর সাথে আলোচনা করুন।** সে প্রশ্ন করবে, দরকারি লাইব্রেরি খুঁজবে, তারপর `SPEC.md` লিখবে। পরীক্ষাগুলোও ওই একই ফাইলে থাকে।
3. **Muse-কে `SPEC.md` আর নিচের প্রম্পটটা দিন।** Claude প্রম্পটের `< >` জায়গাগুলো আপনার প্রজেক্টের নাম, ওয়েবসাইট, প্রোগ্রাম আর লাইব্রেরি দিয়ে ভরে দেয়। এই নামেই আপনার GitHub-এ একটা private রিপো হবে।
4. **প্রথমবার GitHub-এর লিংক খুলে কোডটা বসান।** Muse শুরুতেই লিংক আর কোড দেখাবে।
5. **আগাম পরীক্ষার ফল আসবে।** পাস হলে Muse নিজেই বানানো শুরু করে। ফেল হলে রিপোর্টের ফাইলটা Claude-কে দিন, Claude স্পেক ঠিক করে দেবে।
6. **শেষে `main`-এ Merge করবেন আপনি।** তার আগে Claude-কে শেষবার দেখিয়ে নিন।

### Muse-এর একটাই প্রম্পট

```text
Build the product in the attached SPEC.md. I approve everything in it. Work on your own until it is finished: decide what can be undone, install what is missing, and ask me only when nothing can go on without me. Talk to me in easy Bangla, in Bangla script.

1. Get the kit: git clone --depth 1 https://github.com/almazid-shisir/ohmymuse ~/workspace/ohmymuse
   If that folder is already there, run git -C ~/workspace/ohmymuse pull instead.
2. Get all website permissions now, while I am here. Tell me first that several cards may come and that I should choose the lasting Allow on each. Then run this in the shell, not in your browser:
   ~/workspace/ohmymuse/scripts/websites.sh <websites of this project>
   It knocks once at each website of the kit and of this project. If it says NOT OPEN, name those websites to me and run it again after my answer.
3. Run ~/workspace/ohmymuse/scripts/login.sh and show me its links and codes at once. Go on with the next step while I open them.
4. Set up the environment: run ~/workspace/ohmymuse/scripts/bootstrap.sh. It installs Pixi and all tools of the kit in a few minutes and ends with READY. Show me each new link it prints. If it stops with an error, fix the cause and run it again.
5. Then install what this project needs on top: ~/workspace/bin/add-tool.sh <programs of this project>
   The first check installs and tries the libraries of the project: <libraries of this project>.
6. Read ~/AGENTS.md and ~/workspace/custom-skills/beast-build/SKILL.md. Follow the skill from its part 1 for the project <name> with my SPEC.md: the private repository, the hook, the hourly job, the first check, then the build.
7. After the first check tell me in a few lines whether it passed, and give me its file. If it passed, go on building without waiting for me. If it failed, wait for my new SPEC.md.
8. Go on until ~/workspace/bin/next.py <name> says FINISHED.
```

### Muse-এর সেটিংসে একবার যা বদলাবেন

Muse নিজে এগুলো বদলাতে পারে না। একবার করে দিলে প্রশ্ন কম আসার কথা।

- **Settings → Browser:** "Visit websites" আর "Download files" Allow করুন।
- **Settings → Permissions:** web access আর connectors-এ "Ask for some actions" রাখুন। দুটোর মধ্যে এটাতেই কম প্রশ্ন আসে।
- **ওয়েবসাইট হাতে যোগ করা যায় না।** তাই প্রম্পটের ২ নম্বর ধাপে Muse সবগুলোতে একবার করে ঢোকে। যত কার্ড আসে, প্রতিটাতে স্থায়ী Allow বাছুন। কিটের সাইটগুলো: `github.com`, `api.github.com`, `release-assets.githubusercontent.com`, `raw.githubusercontent.com`, `conda.anaconda.org`, `registry.npmjs.org`, `cdn.playwright.dev`, `storage.googleapis.com`, `playwright.download.prss.microsoft.com`, `index.crates.io`, `static.crates.io`, `pypi.org`, `files.pythonhosted.org`, `blood-lang.org`, `context7.com`, `www.skills.sh`।
- **ঘণ্টার কাজটা শুরুতেই একবার চলে।** সেটা আলাদা করে অনুমতি চাইলে সেখানেও স্থায়ী Allow বাছুন।
- **Muse-এর নিজের সেফটি চেকের কোনো সুইচ নেই।** তাই মাঝে মাঝে সে একটা প্রশ্ন করতেই পারে। তখন শুধু ওই এজেন্ট থামে, বাকিরা কাজ চালিয়ে যায়।

## যা নিজে নিজে হয়

| ধাপ | কী হয় |
|---|---|
| সেটআপ | সব টুল বসে আপনার Muse-এর হোম ফোল্ডারে, সবচেয়ে নতুন ভার্সনে। কম্পিউটার রিসেট হলেও থাকে। |
| আগাম পরীক্ষা | প্রতিটা লাইব্রেরি খালি একটা প্রজেক্টে সত্যি বসিয়ে দেখা হয়। প্রতিটা ঝুঁকির জন্য একটা এজেন্ট ছোট একটা পরীক্ষা করে। আরেকজন খোঁজে এই কাজের জন্য অন্য কারও ভালো স্কিল আছে কি না, আর ভালো হলে সেটা যারা বানাবে তাদের দেয়। |
| বানানো | শুরুতে ৬টা এজেন্ট একসাথে কাজ করে। যত অংশ শেষ হয় তত বাড়ে, ১০টা পর্যন্ত। মেমোরি কম থাকলে কম চলে। প্রতিটা অংশের আলাদা ফোল্ডার। |
| যাচাই | প্রতিটা অংশ আরও দুজন নতুন এজেন্ট দেখে: একজন কোড পড়ে, একজন ব্যবহার করে। একই সময়ে GitHub কোডের সব টেস্ট চালায়, আর এই অংশসহ শেষ হওয়া সব অংশের পরীক্ষা। |
| ঠিক করা | ভুল পেলে নতুন একজন এজেন্ট ঠিক করে, আবার যাচাই হয়। ছয়বারেও না মিটলে ওই অংশটা থামে আর আপনাকে জিজ্ঞেস করে। |
| শেষ | পুরো জিনিসটা একবার শুরু থেকে শেষ পর্যন্ত ব্যবহার করে দেখা হয়। তারপর আপনার জন্য একটা pull request খোলে। |

- **কোড সেভ থাকে।** পুরো প্রজেক্ট প্রায় প্রতি মিনিটে আপনার private রিপোতে ওঠে, অর্ধেক লেখা ফাইলও। বাদ যায় শুধু `.gitignore`-এ লেখা ফাইল আর ৯৫ MB-র বড় ফাইল। বাকি সব যেমন আছে তেমনই ওঠে, `.env` ফাইলও।
- **কাজ কতদূর হলো:** আপনার প্রজেক্টের রিপোতে `muse` ব্রাঞ্চের `muse.md`। কিছু বদলালে প্রায় এক মিনিটের মধ্যে নতুন হয়।
- **আপনি না থাকলেও চলার কথা।** কাজ থেমে গেলে একটা hook আর ঘণ্টায় একবারের একটা কাজ Muse-কে আবার জাগায়।
- **মাঝখানে প্রশ্ন করতে পারেন।** Muse উত্তর দিয়ে কাজ চালিয়ে যায়। শুধু "থামো" বললে থামে।
- **থামাতে চাইলে** Muse-কে বলুন: `next.py pause <name>`। আবার চালাতে: `next.py go <name>`। যে এজেন্টরা কাজ করছে তারা আগে হাতের কাজ শেষ করে।

## কার কাছ থেকে কী নেওয়া

কাজের পদ্ধতি আমরা বানাইনি, অন্যদেরটা হুবহু কপি করা। ভার্সন, লাইসেন্স আর কী বাদ বা বদল হয়েছে তার পুরো তালিকা [`library/README.md`](library/README.md)-তে।

| কী | কার | এখানে কী কাজে লাগে |
|---|---|---|
| [pstack](https://github.com/cursor/plugins/tree/main/pstack) | Lauren Tan | অনেক এজেন্ট একসাথে চালানো, যাচাই করা, শেষ করা (Autopilot-full) |
| [AI Rulebook](https://github.com/anefzaoui/ai-rulebook) | Ahmed Nefzaoui | `AGENTS.md`-এর Work Rules আর প্রতিটা এজেন্টের নির্দেশ। প্রায় ১,০৭০ বার এজেন্ট চালিয়ে শেখা। |
| [Superpowers](https://github.com/obra/superpowers) | Jesse Vincent | আগে টেস্ট লেখা, ভুলের আসল কারণ খোঁজা, Claude-এর আলোচনার ধরন |
| [GSD](https://github.com/gsd-build/get-shit-done) | Lex Christopherson | আগাম পরীক্ষা, আর ধাপে ধাপে ভাগ করা |
| [Ralph](https://github.com/snarktank/ralph) | snarktank, [Geoffrey Huntley](https://ghuntley.com/ralph/)-এর আইডিয়া থেকে | শেষ না হওয়া পর্যন্ত বারবার নতুন এজেন্ট |
| [ohmyrust](https://github.com/agnogad/ohmyrust) | agnogad | Rust-এর স্কিল আর কোড পরীক্ষা |
| [Blood](https://github.com/anomalyco/blood) | Anomaly | Blood ভাষা আর তার পুরো স্কিল |
| [Bloodwright](https://github.com/raihankhan-rk/bloodwright) | raihankhan-rk | নিজের বানানো অ্যাপ ব্রাউজারে দেখা আর টেস্ট করা |
| [Context7](https://github.com/upstash/context7) | Upstash | লাইব্রেরির আজকের ডকুমেন্ট পড়া |
| `deep-research-skill-finder` | এই কিটের মালিক | কোনো কাজের স্কিল না থাকলে [skills.sh](https://www.skills.sh) থেকে খুঁজে আনা। আইডিয়া আর নাম তার। Muse-এর জন্য স্ক্রিপ্টটা নতুন করে লেখা। |
| ডিজাইন, React, Postgres, ব্রাউজার টেস্ট আর Python-এর পাঁচটা স্কিল | Anthropic, Vercel, Supabase, Seth Hobson, Jeffallan | দরকার হলে Muse পড়ে |
| [SkillSpector](https://github.com/NVIDIA/SkillSpector) | NVIDIA | স্কিল স্ক্যানের আইডিয়া। এখানে তার ছোট, নতুন করে লেখা একটা রূপ: প্রতিটা স্কিল দেখানোর আগেই স্ক্যান হয়। সব কৌশল ধরতে পারে না, তাই এজেন্ট নিজেও পড়ে দেখে। |

আমাদের নিজেদের লেখা শুধু এগুলো: সবগুলোকে Muse-এ জোড়া লাগানোর স্ক্রিপ্ট (`scripts/`), GitHub-এর পরীক্ষক (`project-template/`), Muse আর Claude-এর স্কিল দুটো, Muse-এর পরিচয়ের ফাইলগুলো, `library/muse.md` আর `tests/`। কপি করা প্রতিটা অংশ তার লেখকের লাইসেন্সে চলে। আমাদের নিজেদের ফাইলে এখনো কোনো লাইসেন্স নেই।

### AI Rulebook-এর কোন পাতা কোথায় কাজ করে

| পাতা | কোথায় |
|---|---|
| `rules/work-rules.md` | `native-files/AGENTS.md`। Muse প্রতিটা চ্যাটে পড়ে। |
| `rules/session-controls.md` | আপনি "progress check", "away mode", "self-audit" বা "polish rounds" বললে Muse এই পাতা মেনে চলে। "Hand over a big task" আছে উপরের প্রম্পটে। |
| `agents/roles/` | যে বানায়, যে যাচাই করে, যে ঠিক করে, যে জোড়া লাগায়, সবার নির্দেশ এখান থেকে তৈরি হয়। বাকি ভূমিকাগুলো চলে `brief.py <row>` দিয়ে। |
| `agents/common.md`, `agents/voice.md` | প্রতিটা এজেন্টের নির্দেশের ভেতরে |
| `agents/roles/coordinator.md` | মূল Muse এটা পড়ে বাকিদের চালায় |
| `checks.md` | Claude-এর স্কিলে টেস্ট লেখার নিয়ম, আর GitHub-এর পরীক্ষক |
| `enforcement.md` | git hook আর GitHub-এর পরীক্ষক |
| `principles.md`, `beyond-code.md` | কোনো নিয়মে না মিললে, বা কাজটা কোড না হলে Muse পড়ে |

**যে অংশ Muse-এ চলে না:** Rulebook-এর `kit/` ভুল কমান্ড চলার আগেই আটকায়। Muse-এর hook কিছু আটকাতে পারে না, শুধু কিছুক্ষণ পরপর দেখে। তাই ওই নিয়মগুলো Muse-এর কম্পিউটারে শুধু লেখা নির্দেশ। আসল বাধা GitHub-এ।

## কোন ধরনের লেখা এজেন্ট মানে

`AGENTS.md`, `SOUL.md` আর এজেন্টদের নির্দেশ এই গবেষণাগুলো দেখে লেখা:

| কী পাওয়া গেছে | এখানে কী করা হয়েছে |
|---|---|
| কাজের ঠিক আগে নিয়মটা আবার বললে ভাঙে ১.৭% বার, শুধু `AGENTS.md`-এ থাকলে ৩৮.১% ([2612.09551](https://arxiv.org/abs/2612.09551)) | প্রতিটা নির্দেশের শেষে, কাজের ঠিক আগে, সবচেয়ে জরুরি নিয়মগুলো আবার আছে |
| সরাসরি আদেশ "যদি...তাহলে" ধরনের লেখার চেয়ে বেশি মানা হয় ([2611.04367](https://arxiv.org/abs/2611.04367)) | নিয়মগুলো সরাসরি "এটা করো" |
| এজেন্ট কাজের ধাপের নিয়ম মানে মাত্র ৩৮ থেকে ৫৩% ([2612.12229](https://arxiv.org/abs/2612.12229)) | ধাপগুলো স্ক্রিপ্ট চালায়, এজেন্টের মনে রাখার উপর ছাড়া হয়নি |
| "সবচেয়ে ছোট বদলটা করো" বললে বাড়তি কোডের মাপ ৪০% কমে, টেস্টের ফাইল বাদ দিলে ১৪% ([2612.04613](https://arxiv.org/abs/2612.04613)) | এই লাইনটা `SOUL.md` আর প্রতিটা নির্দেশে আছে |
| ডকুমেন্ট আর কোড না মিললে কোড মানতে বলা একটা লাইনে ৪.২% থেকে ৯১.৪% হয় ([2610.30571](https://arxiv.org/abs/2610.30571)) | এই লাইনটাও আছে |
| আটকে গেলে জানানোর একটা টুল দিলে, পুরো বাজেট শেষ করে ফেলা কাজ ৩৪% থেকে ৬.৭%-এ নামে ([2610.31895](https://arxiv.org/abs/2610.31895)) | `BLOCKED`, `FLAGGED` আর `SPEC PROBLEM:` |
| "টেস্ট ভুল হলে স্পেক মানো, আর সেটা জানানো ভালো ফল" বলে দিলে ভুল টেস্টের সাথে কোড মেলানো ৮৮% থেকে ০%-এ নামে। প্রাথমিক ফল, মাত্র ২০টা কাজ থেকে ([2610.04793](https://arxiv.org/abs/2610.04793)) | `AGENTS.md`-এর একটা নিয়ম, এজেন্টদের নির্দেশে, আর টেস্ট বদলাতে গেলে git যা বলে তাতে |
| "টেস্ট পাস করানোর জন্য আলাদা কোড লিখো না": এই বাক্য ছাড়া ৬০ বারে ২২ বার ফাঁকি, থাকলে ১ বার ([2611.23335](https://arxiv.org/abs/2611.23335)) | বাক্যটা হুবহু আছে |
| "শেষ না হওয়া পর্যন্ত চালাও" আর "আন্দাজ না করে খুঁজে দেখো" কাজে দেয় ([OpenAI](https://developers.openai.com/cookbook/examples/gpt4-1_prompting_guide)) | `SOUL.md`-এর দুটো লাইন |
| Muse Spark লেখার শুরুর দিকে বেশি মন দেয় ([Meta](https://dev.meta.ai/docs/muse-spark-open/prompting)) | যে নিয়ম সবসময় খাটে সেগুলো `AGENTS.md`-এ সবার আগে |
| "তুমি বিশ্বসেরা ইঞ্জিনিয়ার" বললে এজেন্ট নির্দেশ ১৭ থেকে ৩০ পয়েন্ট কম মানে ([2611.31264](https://arxiv.org/abs/2611.31264))। হুমকি বা বকশিশের লোভেও লাভ নেই ([Wharton](https://gail.wharton.upenn.edu/research-and-insights/techreport-threaten-or-tip/))। | এমন কোনো লেখা নেই |
| `AGENTS.md`-এর মতো নির্দেশের ফাইল থাকলেই কাজ বেশি সফল হয় না, আর এক গবেষণায় খরচ ২০%-এর বেশি বেড়েছে ([2602.11988](https://arxiv.org/abs/2602.11988), [2607.27250](https://arxiv.org/abs/2607.27250)) | Muse যা প্রতিটা চ্যাটে পড়ে তা সব মিলিয়ে ২,৫০০ শব্দের নিচে |
| ছোট, এক কাজের স্কিল বড় স্কিলের চেয়ে ভালো ([2602.12670](https://arxiv.org/abs/2602.12670)) | বাকি সব `library/`-তে, দরকার হলে পড়ে |
| ঠিক স্কিলটা হাতে পেলে কাজ সফল হয় ৫৫.৪%, কোনো স্কিল না থাকলে ৩৫.৪%। ৩৪ হাজার স্কিলের ভিড়ে নিজে খুঁজতে হলে ৪০.১%, আর বেমানান স্কিল পেলে কোনো কোনো মডেল স্কিল ছাড়ার চেয়েও খারাপ করে ([2604.04323](https://arxiv.org/abs/2604.04323)) | বানানোর আগে একজন এজেন্ট খোঁজে, পড়ে আর বাছে। বাকিরা বাছাই করাটা নিজের নির্দেশেই পায়। ভালো কিছু না মিললে কিছুই নেওয়া হয় না। |
| এজেন্ট যে টেস্ট দেখে, কোড সেটার সাথে মিলিয়ে দেয় ([2605.21384](https://arxiv.org/abs/2605.21384)) | কয়েকটা পরীক্ষা Claude আলাদা রাখে, শেষে চালায় |

ধার করা প্রতিটা লাইনের উৎস [`library/README.md`](library/README.md#where-the-wording-of-our-own-texts-comes-from)-তে আছে।

বেশি এজেন্ট মানেই বেশি ভালো না। একসাথে চালালে টোকেন লাগে ১.৪ থেকে ৩.৩ গুণ, আর লাভ হয় মূলত খুব লম্বা কাজে ([2610.10263](https://arxiv.org/abs/2610.10263))। তাই ৬ দিয়ে শুরু, আর একে অন্যের উপর নির্ভর করে এমন কাজ একসাথে চলে না।

## কোনটা আটকায়, কোনটা শুধু সাহায্য করে

| কোথায় | কী করে | ফাঁকি দেওয়া যায়? |
|---|---|---|
| GitHub-এর পরীক্ষক | স্পেক বা টেস্ট বদলানো, টেস্ট বাদ দেওয়া, ভাঙা কোড, আর `Verified:` ও `Not verified:` লাইন ছাড়া pull request ধরে। লাল হলে Muse-এর স্ক্রিপ্ট Merge করে না। | তালা না থাকলে হাতে Merge করা যায় |
| git hook | `main`-এ সরাসরি কোড, স্পেক বদলানো, GitHub-এর জন্য বেশি বড় ফাইল আর জোর করে push থামায় | যায়, `--no-verify` দিয়ে |
| লেখা নির্দেশ | বাকি সব | যায় |

- **`main`-এ আসল তালা (ইচ্ছা হলে):** প্রজেক্টের ভেতরে `~/workspace/bin/lock.sh on`, তারপর `lock.sh test`। এটা চলে public রিপোতে, বা GitHub Pro থাকলে। তালা দেওয়ার পর নতুন স্পেকও pull request হয়ে ঢুকবে। Muse আপনার নিজের GitHub লগইন দিয়ে চললে সে তালাটা খুলতেও পারে।
- **ফ্রি GitHub-এ private রিপোর জন্য মাসে [১২ ডলারের পরীক্ষা ফ্রি](https://docs.github.com/en/billing/concepts/product-billing/github-actions), মানে প্রায় ২,০০০ মিনিট।** শেষ হয়ে গেলে একই পরীক্ষা Muse-এর কম্পিউটারে চলে, কাজ থামে না। মিনিটে মিনিটে সেভ করতে এই মিনিট খরচ হয় না। GitHub-এ কার্ড যোগ করা থাকলে বাড়তি মিনিটের টাকা কাটতে পারে। সেটা না চাইলে GitHub-এর Billing → Budgets and alerts-এ Actions-এর জন্য ০ ডলারের বাজেট দিন, আর "Stop usage when budget limit is reached" চালু করুন।

পরীক্ষক যা ধরতে পারে না: নামমাত্র টেস্ট (`assert True`), টেস্টের সাথে মিলিয়ে হাতে লেখা উত্তর, আর এমন টেস্ট কমান্ড যা শুধু লেখা ছাপায়। এগুলোর জন্য আছে দুজন যাচাইকারী এজেন্ট, Claude-এর আলাদা রাখা পরীক্ষা আর শেষ রিভিউ।

## ভেতরে কী আছে

| ফোল্ডার | কী |
|---|---|
| `claude-skill/` | Claude-এর স্কিল: Muse-এর পুরো আর্কিটেকচার, আলোচনা, স্পেক, প্রম্পট, শেষ রিভিউ |
| `native-files/` | Muse-এর পরিচয়, স্বভাব, মেমোরি আর নিয়ম |
| `custom-skills/` | Muse-এর স্কিল। মূলটা `beast-build`। |
| `library/` | অন্যদের পদ্ধতি, হুবহু |
| `scripts/` | সেটআপ, বিল্ড চালানো (`next.py`), লাইভ সেভ (`sync.sh`), লগইন আর বাকি সাহায্য |
| `project-template/` | নতুন প্রজেক্টের ছাঁচ আর GitHub-এর পরীক্ষক |
| `pixi-global/`, `node-tools/` | কোন টুল বসবে, আর যে ভার্সনগুলো পরীক্ষা করা |
| `tests/` | এই কিট নিজে ঠিক আছে কি না তার পরীক্ষা |
| `docs/` | ব্যবহারের গাইড |

**টুলের ভার্সন:** নতুন সেটআপে সবসময় সবচেয়ে নতুনটা বসে। নতুনটা না চললে পরীক্ষা করা ভার্সন বসে। পরে নতুন করতে `scripts/bootstrap.sh --update`, পরীক্ষা করা ভার্সনে ফিরতে `--tested-versions`। প্রতিটা প্রজেক্ট নিজের Rust আর Blood-এর ভার্সন মনে রাখে।

## কী পরীক্ষা হয়েছে, কী হয়নি

**হয়েছে**, প্রতিটা বদলের পর GitHub-এ আবার চলে:
- খালি কম্পিউটারে পুরো সেটআপ, মাঝখানে বন্ধ করা, রিসেট, ইন্টারনেট ছাড়া চালানো।
- স্পেক থেকে শেষ pull request পর্যন্ত পুরো পথ। এখানে GitHub, এজেন্ট আর কম্পিউটারের চেক নকল। স্ক্রিপ্ট, git আর পরীক্ষক আসল।
- একই পথে দশ রকমের বিপদ। যেমন সেটআপ মাঝপথে থেমে যাওয়া, আপনার মুছে ফেলা ব্রাঞ্চ, যাচাইয়ের মাঝখানে বদলানো স্পেক, আর যে টেস্ট কখনো শেষ হয় না।
- পরীক্ষককে ঠকানোর চেষ্টা Python, Rust, Web আর Blood-এ।
- Claude-এর স্কিলের উদাহরণ থেকে একটা পুরো Rust ওয়েব অ্যাপ, ব্রাউজার টেস্টসহ। অ্যাপের কোডটা আগে থেকে লেখা, এজেন্টের লেখা না।
- আসল skills.sh আর আসল GitHub থেকে স্কিল খোঁজা আর পড়া।

**হয়নি:**
- **আসল Muse-এ এই কিট এখনো চলেনি।** সব পরীক্ষা হয়েছে GitHub-এর কম্পিউটারে, Muse-এর মতো করে সাজিয়ে।
- শুরুতে সব ওয়েবসাইটের কার্ড সত্যি একসাথে আসে কি না, আর পরে আর না আসে কি না।
- hook বা ঘণ্টার কাজ থেকে জাগা Muse নতুন এজেন্ট চালাতে পারে কি না জানা নেই। না পারলে সে মূল চ্যাটে একটা লাইন লিখে জানাবে।
- বড় কাজে একসাথে অনেক এজেন্ট। আসল Muse-এ মালিকের এক পরীক্ষায় ১০টা একসাথে শুরু হয়েছে, তবে ছোট কাজে, আর Muse-এর সেফটি চেক তার ৪টা থামিয়েছে।
- লিংক আর কোড দিয়ে GitHub লগইন, আর `gate.yml`, `judge.yml`, `lock.sh` একটা আসল private প্রজেক্টে।
- খুঁজে আনা স্কিলে Muse-এর কাজ সত্যি কতটা ভালো হয়। উপরের গবেষণাটা অন্য মডেল দিয়ে করা।
- Context7 থেকে উত্তর আনা। লগইন ছাড়া চেষ্টা করলে "quota exceeded" এসেছে। লগইন ফ্রি, Muse সেটার লিংকও দেখাবে।

তাই প্রথমে ছোট একটা অ্যাপ দিয়ে শুরু করুন।
