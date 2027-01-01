# ohmymuse

আপনি আর Claude মিলে ঠিক করেন কী বানাতে হবে। Muse সেটা নিজে নিজে বানায় আর পরীক্ষা করে। প্রতিটা অংশের শেষ বিচার করে GitHub।

Muse মানে Meta-র muse.ai-এর এজেন্ট। এই রিপো তার কম্পিউটার সাজায়, আর একটা `SPEC.md` থেকে পুরো প্রজেক্ট শেষ হওয়া পর্যন্ত তাকে চালায়।

## কীভাবে ব্যবহার করবেন

1. **Claude-এ স্কিলটা বসান, একবারই।** [muse-architect.zip](claude-skill/muse-architect.zip) ডাউনলোড করুন। তারপর [claude.ai/plugins](https://claude.ai/plugins) → Add → Upload plugin। Claude-এর Settings → Capabilities-এ "Code execution and file creation" চালু থাকতে হবে।
2. **Claude-এর সাথে আলোচনা করুন।** সে প্রশ্ন করবে, দরকারি লাইব্রেরি খুঁজবে, তারপর `SPEC.md` লিখবে। পরীক্ষাগুলোও ওই একই ফাইলে থাকে।
3. **Muse-কে `SPEC.md` আর নিচের প্রম্পটটা দিন।** Claude প্রম্পটের `< >` জায়গাগুলো আপনার প্রজেক্টের নাম, ওয়েবসাইট আর ডিপেন্ডেন্সি দিয়ে ভরে দেয়। এই নামেই আপনার GitHub-এ একটা private রিপো হবে।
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

Muse নিজে এগুলো বদলাতে পারে না। একবার করে দিলে বারবার Allow চাপতে হবে না।

- **Settings → Browser:** "Visit websites" আর "Download files" Allow করুন।
- **Settings → Permissions:** web access আর connectors-এ "Ask for some actions" রাখুন। দুটোর মধ্যে এটাতেই কম প্রশ্ন আসে।
- **ওয়েবসাইট হাতে যোগ করা যায় না।** তাই প্রম্পটের ২ নম্বর ধাপে Muse সবগুলোতে একবার করে ঢোকে। যত কার্ড আসে, প্রতিটাতে স্থায়ী Allow বাছুন। কিটের সাইটগুলো: `github.com`, `api.github.com`, `release-assets.githubusercontent.com`, `raw.githubusercontent.com`, `conda.anaconda.org`, `registry.npmjs.org`, `cdn.playwright.dev`, `index.crates.io`, `static.crates.io`, `pypi.org`, `files.pythonhosted.org`, `blood-lang.org`, `context7.com`, `www.skills.sh`।
- **ঘণ্টার কাজটা শুরুতেই একবার চলে।** সেটা আলাদা করে অনুমতি চাইলে সেখানেও স্থায়ী Allow বাছুন।
- **Muse-এর নিজের সেফটি চেকের কোনো সুইচ নেই।** তাই মাঝে মাঝে সে একটা প্রশ্ন করতেই পারে। তখন শুধু ওই এজেন্ট থামে, বাকিরা কাজ চালিয়ে যায়।

## যা নিজে নিজে হয়

| ধাপ | কী হয় |
|---|---|
| সেটআপ | সব টুল বসে আপনার Muse-এর হোম ফোল্ডারে, সবচেয়ে নতুন ভার্সনে। কম্পিউটার রিসেট হলেও থাকে। |
| আগাম পরীক্ষা | প্রতিটা লাইব্রেরি খালি একটা প্রজেক্টে সত্যি বসিয়ে দেখা হয়। প্রতিটা ঝুঁকির জন্য একটা এজেন্ট ছোট একটা পরীক্ষা করে। আরেকজন খোঁজে এই কাজের জন্য অন্য কারও ভালো স্কিল আছে কি না, আর ভালো হলে সেটা যারা বানাবে তাদের দেয়। |
| বানানো | শুরুতে ৬টা, সব ঠিকঠাক চললে ১০টা পর্যন্ত এজেন্ট একসাথে কাজ করে। প্রত্যেকের আলাদা ফোল্ডার। |
| যাচাই | প্রতিটা অংশ আরও দুজন নতুন এজেন্ট দেখে: একজন কোড পড়ে, একজন ব্যবহার করে। তারপর GitHub সব টেস্ট চালায়। |
| ঠিক করা | ভুল পেলে নতুন একজন এজেন্ট ঠিক করে, আবার যাচাই হয়। সব সবুজ না হওয়া পর্যন্ত এভাবেই চলে। |
| শেষ | পুরো জিনিসটা একবার শুরু থেকে শেষ পর্যন্ত ব্যবহার করে দেখা হয়। তারপর আপনার জন্য একটা pull request খোলে। |

- **কোড হারায় না।** পুরো ফোল্ডার প্রায় প্রতি মিনিটে GitHub-এ ওঠে, অর্ধেক লেখা ফাইলও।
- **কাজ কতদূর হলো:** আপনার প্রজেক্টের রিপোতে `muse` ব্রাঞ্চের `muse.md`। এটাও প্রায় প্রতি মিনিটে নতুন হয়।
- **আপনি না থাকলেও চলে।** কাজ থেমে গেলে একটা hook আর ঘণ্টায় একবারের একটা কাজ Muse-কে আবার জাগায়।
- **থামাতে চাইলে** Muse-কে বলুন: `next.py pause <name>`। আবার চালাতে: `next.py go <name>`।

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
| [SkillSpector](https://github.com/NVIDIA/SkillSpector) | NVIDIA | স্কিল স্ক্যানের আইডিয়া। এখানে তার ছোট, নতুন করে লেখা একটা রূপ: প্রতিটা স্কিল দেখানোর আগেই স্ক্যান হয়। সব কৌশল ধরতে পারে না, তাই এজেন্ট নিজেও পড়ে দেখে। |

আমাদের নিজেদের লেখা শুধু এগুলো: সবগুলোকে Muse-এ জোড়া লাগানোর স্ক্রিপ্ট (`scripts/`), GitHub-এর পরীক্ষক (`project-template/`), Muse আর Claude-এর স্কিল দুটো, আর Muse-এর পরিচয়ের ফাইলগুলো।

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
| "সবচেয়ে ছোট বদলটা করো" বললে বাড়তি কোড ৪০% কমে ([2612.04613](https://arxiv.org/abs/2612.04613)) | এই লাইনটা `SOUL.md` আর প্রতিটা নির্দেশে আছে |
| ডকুমেন্ট আর কোড না মিললে কোড মানতে বলা একটা লাইনে ৪.২% থেকে ৯১.৪% হয় ([2610.30571](https://arxiv.org/abs/2610.30571)) | এই লাইনটাও আছে |
| আটকে গেলে কাকে বলবে তা ঠিক করা থাকলে বৃথা চেষ্টা ৩৪% থেকে ৬.৭%-এ নামে ([2610.31895](https://arxiv.org/abs/2610.31895)) | `BLOCKED`, `FLAGGED` আর `SPEC PROBLEM:` |
| "শেষ না হওয়া পর্যন্ত চালাও, আন্দাজ না করে খুঁজে দেখো, আগে প্ল্যান করো" কাজে দেয় ([OpenAI](https://cookbook.openai.com/examples/gpt4-1_prompting_guide)) | `SOUL.md`-এর প্রথম তিনটা কাজের নিয়ম |
| যে নিয়ম মানতেই হবে সেটা আগে লিখতে হয় ([Meta-র Muse Spark গাইড](https://github.com/meta-models/meta-oss-cookbook/blob/main/muse-spark/prompting/README.md)) | `AGENTS.md`-এর ক্রম |
| "তুমি বিশ্বসেরা ইঞ্জিনিয়ার", হুমকি বা বকশিশের লোভে ফল ভালো হয় না ([2512.05858](https://arxiv.org/abs/2512.05858), [Wharton](https://gail.wharton.upenn.edu/research-and-insights/techreport-threaten-or-tip/)) | এমন কোনো লেখা নেই |
| লম্বা নির্দেশের ফাইলে কাজ ভালো হয় না, খরচ ২০% বাড়ে ([2602.11988](https://arxiv.org/abs/2602.11988), [2607.27250](https://arxiv.org/abs/2607.27250)) | Muse যা প্রতিটা চ্যাটে পড়ে তা সব মিলিয়ে ২,৫০০ শব্দের নিচে |
| ছোট, এক কাজের স্কিল বড় স্কিলের চেয়ে ভালো ([2602.12670](https://arxiv.org/abs/2602.12670)) | বাকি সব `library/`-তে, দরকার হলে পড়ে |
| ঠিক স্কিলটা হাতে পেলে কাজ সফল হয় ৫৫.৪%, কোনো স্কিল না থাকলে ৩৫.৪%। ৩৪ হাজার স্কিলের ভিড়ে নিজে খুঁজতে হলে ৪০.১%, আর বেমানান স্কিল পেলে কোনো কোনো মডেল স্কিল ছাড়ার চেয়েও খারাপ করে ([2604.04323](https://arxiv.org/abs/2604.04323)) | বানানোর আগে একজন এজেন্ট খোঁজে, পড়ে আর বাছে। বাকিরা বাছাই করাটা নিজের নির্দেশেই পায়। ভালো কিছু না মিললে কিছুই নেওয়া হয় না। |
| এজেন্ট যে টেস্ট দেখে, কোড সেটার সাথে মিলিয়ে দেয় ([2605.21384](https://arxiv.org/abs/2605.21384)) | কয়েকটা পরীক্ষা Claude আলাদা রাখে, শেষে চালায় |

বেশি এজেন্ট মানেই বেশি ভালো না, কখনো শুধু খরচ বাড়ে ([2610.10263](https://arxiv.org/abs/2610.10263))। তাই ৬ দিয়ে শুরু, আর একে অন্যের উপর নির্ভর করে এমন কাজ একসাথে চলে না।

## কোনটা আটকায়, কোনটা শুধু সাহায্য করে

| কোথায় | কী করে | ফাঁকি দেওয়া যায়? |
|---|---|---|
| GitHub-এর পরীক্ষক | স্পেক বা টেস্ট বদলানো, টেস্ট বাদ দেওয়া, ভাঙা কোড, প্রমাণ ছাড়া রিপোর্ট ধরে। লাল হলে Muse-এর স্ক্রিপ্ট Merge করে না। | তালা না থাকলে হাতে Merge করা যায় |
| git hook | `main`-এ সরাসরি কোড, স্পেক বদলানো আর জোর করে push থামায় | যায়, `--no-verify` দিয়ে |
| লেখা নির্দেশ | বাকি সব | যায় |

- **`main`-এ আসল তালা (ইচ্ছা হলে):** প্রজেক্টের ভেতরে `~/workspace/bin/lock.sh on`, তারপর `lock.sh test`। এটা চলে public রিপোতে, বা GitHub Pro থাকলে। তালা দেওয়ার পর নতুন স্পেকও pull request হয়ে ঢুকবে।
- **ফ্রি GitHub-এ private রিপোর জন্য মাসে [১২ ডলারের পরীক্ষা ফ্রি](https://docs.github.com/en/billing/concepts/product-billing/github-actions), মানে প্রায় ২,০০০ মিনিট।** শেষ হয়ে গেলে একই পরীক্ষা Muse-এর কম্পিউটারে চলে, কাজ থামে না। মিনিটে মিনিটে সেভ করতে এই মিনিট খরচ হয় না।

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

**টুলের ভার্সন:** নতুন সেটআপে সবসময় সবচেয়ে নতুনটা বসে। নতুনটা না চললে পরীক্ষা করা ভার্সন বসে। পরে নতুন করতে `scripts/bootstrap.sh --update`, পরীক্ষা করা ভার্সনে ফিরতে `--tested-versions`। প্রতিটা প্রজেক্ট নিজের Rust আর Blood-এর ভার্সন মনে রাখে।

## কী পরীক্ষা হয়েছে, কী হয়নি

**হয়েছে**, প্রতিটা বদলের পর GitHub-এ আবার চলে:
- খালি কম্পিউটারে পুরো সেটআপ, মাঝখানে বন্ধ করা, রিসেট, ইন্টারনেট ছাড়া চালানো।
- স্পেক থেকে শেষ pull request পর্যন্ত পুরো পথ। এখানে GitHub আর এজেন্ট নকল, বাকি সব আসল।
- পরীক্ষককে ঠকানোর চেষ্টা Python, Rust, Web আর Blood-এ।
- Claude-এর স্কিলের উদাহরণ থেকে একটা পুরো Rust ওয়েব অ্যাপ, ব্রাউজার টেস্টসহ।
- আসল skills.sh আর আসল GitHub থেকে স্কিল খোঁজা আর পড়া।

**হয়নি:**
- শুরুতে সব ওয়েবসাইটের কার্ড সত্যি একসাথে আসে কি না, আর পরে আর না আসে কি না।
- **আসল Muse-এ এই কিট এখনো চলেনি।** সব পরীক্ষা হয়েছে Muse-এর মতো করে সাজানো কম্পিউটারে।
- hook বা ঘণ্টার কাজ থেকে জাগা Muse নতুন এজেন্ট চালাতে পারে কি না জানা নেই। না পারলে সে মূল চ্যাটে একটা লাইন লিখে জানাবে।
- ৬টার বেশি এজেন্ট বড় কাজে। ১০টা চলেছে শুধু ছোট কাজে।
- লিংক আর কোড দিয়ে GitHub লগইন, আর `gate.yml`, `judge.yml`, `lock.sh` একটা আসল private প্রজেক্টে।
- খুঁজে আনা স্কিলে Muse-এর কাজ সত্যি কতটা ভালো হয়। উপরের গবেষণাটা অন্য মডেল দিয়ে করা।
- Context7 থেকে উত্তর আনা। লগইন ছাড়া চেষ্টা করলে "quota exceeded" এসেছে। লগইন ফ্রি, Muse সেটার লিংকও দেখাবে।

তাই প্রথমে ছোট একটা অ্যাপ দিয়ে শুরু করুন।
