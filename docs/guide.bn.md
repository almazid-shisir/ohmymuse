# ব্যবহারের গাইড: আইডিয়া থেকে শেষ প্রোডাক্ট

[English README](../README.md) · [বাংলা README](../README.bn.md)

তিনজন কাজ করে। **Claude** আপনার সাথে কথা বলে প্ল্যান লেখে। **Muse** বানায়। **GitHub** পরীক্ষা করে। আপনার কাজ চারটা: কথা বলা, অনুমতি দেওয়া, প্রশ্নের উত্তর দেওয়া, শেষে Merge চাপা।

এই কিট আসল Muse-এ এখনো চলেনি। তাই প্রথমে ছোট একটা অ্যাপ বানান।

নিচে প্রজেক্টের নাম ধরা হয়েছে `notes`। ওখানে আপনার প্রজেক্টের নাম লিখবেন।

## ১. Claude-এ স্কিল বসান (একবার)

1. [muse-architect.zip](../claude-skill/muse-architect.zip) নামান।
2. [claude.ai/plugins](https://claude.ai/plugins) → **Add** → **Upload plugin** → ZIP ফাইলটা দিন। Plugins না থাকলে: **Customize → Skills → + → Create skill → Upload a skill**।
3. **Settings → Capabilities**-এ "Code execution and file creation" (নতুন নাম "Create and edit files") চালু রাখুন।

## ২. Claude-এর সাথে কথা বলুন

আগে ভেবে রাখুন: কে ব্যবহার করবে, সে কী কী করবে, কী হলে সর্বনাশ, এখন কী লাগবে না। পছন্দের কোনো অ্যাপ থাকলে তার লিংক বা ছবি দিন।

নতুন চ্যাটে `/` চেপে `muse-architect` বাছুন। তারপর এভাবে লিখুন:

```text
দোকানের বাকির খাতা বানাতে চাই।
ব্যবহার করবে: একজন দোকানদার, ফোনের ব্রাউজারে।
কাজ: কাস্টমারের বাকি লেখা, টাকা পেলে কমানো, কার কত বাকি দেখা।
সর্বনাশ: কোনো হিসাব হারিয়ে যাওয়া।
এখন লাগবে না: লগইন, একাধিক দোকান।
```

ছোট জিনিসে দুই লাইনও যথেষ্ট:

```text
একটা প্রোগ্রাম চাই, যেটা ফোল্ডারের ছবিগুলো তারিখ ধরে সাজায়।
সর্বনাশ: একটা ছবিও মুছে যাওয়া।
```

Claude একবারে একটা প্রশ্ন করবে। উত্তর না জানলে লিখুন:

```text
তুমি হলে কোনটা নিতে? কেন?
```

## ৩. SPEC.md দেখে নিন

`SPEC.md` হলো প্ল্যানের ফাইল। কোড পড়তে হবে না, এই চারটা জায়গা দেখুন:

- **Goal:** এটাই কি চেয়েছিলেন?
- **Not included:** যা বাদ গেছে তাতে রাজি?
- **How each part is judged:** প্রতিটা লাইন বলে "এটা করলে ওটা হবে"। আপনার কথার সাথে মেলে?
- **Dependencies:** যে সারিতে `account` লেখা, সেটা আপনার কাজ। যেমন কোনো সাইটে অ্যাকাউন্ট খোলা। আগেই করে রাখুন।

না বুঝলে Claude-কে লিখুন:

```text
SPEC.md-এর প্রতিটা অংশ এক লাইনে সহজ বাংলায় বলো। আমি কোথায় ভুল বুঝতে পারি?
```

`SPEC.md` সেভ করে রাখুন, পরের ভার্সনে লাগবে। Claude আরেকটা ফাইল দেবে, `held-back-checks.md`। ওটাও সেভ করুন, কিন্তু **Muse-কে দেবেন না।**

## ৪. Muse-কে দিন

প্রথমবারের আগে Muse-এ এই দুটো ঠিক করুন:

- **Settings → Browser:** "Visit websites" আর "Download files" → Allow
- **Settings → Permissions:** web access আর connectors → "Ask for some actions"

তারপর `SPEC.md` attach করুন, Claude-এর দেওয়া প্রম্পটটা পেস্ট করুন, আর পাঠান।

## ৫. প্রথম আধা ঘণ্টা কাছে থাকুন

| যা আসবে | যা করবেন |
|---|---|
| অনেকগুলো অনুমতির কার্ড | প্রতিটাতে স্থায়ী Allow দিন, একবারের Allow না। পাঁচ মিনিটের মধ্যে দিন। দেরি হলে Muse আবার চাইবে। |
| GitHub-এর লিংক আর কোড | লিংক খুলে কোডটা বসান, তারপর Authorize। কোড ১৫ মিনিট চলে। |
| Context7-এর লিংক | ফ্রি। লগইন করলে Muse লাইব্রেরির নতুন ডকুমেন্ট বেশি পড়তে পারে। না করলেও কাজ চলে। |
| `READY` | কম্পিউটার তৈরি। কিছু করার নেই। |
| ঘণ্টার কাজের কার্ড | Muse প্রতি ঘণ্টায় নিজে কাজ এগিয়ে নেয়। এখানেও স্থায়ী Allow। |

কার্ড চোখে না পড়লে উপরে Muse-এর নামে চেপে **Approvals** দেখুন। কোন সাইট Allow হলো, পরে দেখা যায় **Settings → Permissions → Websites**-এ।

## ৬. আগাম পরীক্ষার ফল পড়ুন

Muse একটা ফাইল দেবে: `notes-FIRST-CHECK.md`।

**`Verdict: PASS`** মানে সব ঠিক। Muse বানানো শুরু করে দিয়েছে। আপনার কিছু করার নেই।

**`Verdict: FAIL`** হলে ফাইলটা Claude-কে দিন:

```text
আগাম পরীক্ষা ফেল করেছে। রিপোর্টটা দিলাম। কারণটা সহজ করে বলো, তারপর SPEC.md ঠিক করো।
```

Claude নতুন `SPEC.md` আর ছোট একটা প্রম্পট দেবে। দুটোই Muse-কে দিন। PASS না হওয়া পর্যন্ত এভাবেই চলবে।

**FAIL, কিন্তু `NO` শুধু `Account` লেখা সারিতে:** প্ল্যান ঠিক আছে, আপনার একটা অ্যাকাউন্ট বাকি। কাজটা সেরে Muse-কে লিখুন (`stripe`-এর জায়গায় ওই অ্যাকাউন্টের নাম):

```text
Done. Try it again: ~/workspace/bin/next.py again need-stripe notes
```

## ৭. বানানোর সময়

ফোনে এই পেজটা খুলে দেখুন কাজ কতদূর। GitHub-এ লগইন থাকতে হবে, কারণ প্রজেক্টটা private:

```text
https://github.com/<আপনার GitHub নাম>/notes/blob/muse/muse.md
```

`done` মানে শেষ। `at work` মানে চলছে। `not started` মানে শুরু হয়নি। `CHANGES NEEDED` বা `FAIL` দেখলে ভয় নেই, নতুন একটা এজেন্ট ওটা ঠিক করবে।

থামাতে (চলতি এজেন্টরা হাতের কাজ শেষ করে থামে):

```text
Run ~/workspace/bin/next.py pause notes
```

আবার চালাতে:

```text
Run ~/workspace/bin/next.py go notes, then go on with the build.
```

একসাথে কয়টা এজেন্ট চলবে (১ থেকে ১০):

```text
Run ~/workspace/bin/next.py agents 4
```

**`FOR THE USER` মানে আপনার জন্য প্রশ্ন।** Muse সব প্রশ্ন একসাথে দেয়, নিজের মতামতসহ। নিজের ভাষায় উত্তর দিন। ততক্ষণ বাকি কাজ চলতে থাকে। `SPEC PROBLEM:` লেখা থাকলে, বা না বুঝলে, পুরোটা Claude-কে দিন:

```text
Muse এটা জিজ্ঞেস করেছে। এর মানে কী? আমি কী উত্তর দেব?
```

## ৮. শেষ রিভিউ আর Merge

কাজ শেষ হলে Muse একটা pull request-এর লিংক দেবে। এটা GitHub-এর একটা পেজ, নামের শেষে `ready for you`।

1. [claude.ai/code](https://claude.ai/code) খুলুন, GitHub কানেক্ট করুন, প্রজেক্টটা বাছুন। সাধারণ চ্যাটে Claude pull request দেখতে পায় না। `held-back-checks.md` attach করে লিখুন:

   ```text
   muse-architect স্কিলের part 8 দিয়ে শেষ রিভিউ করো। Pull request: <লিংক>
   আলাদা রাখা পরীক্ষাগুলোও চালাও।
   ```

2. Claude "merge" বললে, আর `judge`-এর পাশে সবুজ টিক থাকলে, সবুজ **Merge pull request** চাপুন, তারপর **Confirm merge**।

Claude "do not merge yet" বললে তাকে ভুলগুলো `SPEC.md`-এ ঢোকাতে বলুন, প্রতিটার টেস্টসহ। নতুন ফাইল আর প্রম্পট Muse-কে দিন।

## ৯. পরের ভার্সন

যে চ্যাটে প্ল্যান বানিয়েছিলেন সেখানেই লিখুন:

```text
notes-এর পরের ভার্সন চাই। নতুন কাজ: নোটের সাথে ছবি রাখা।
```

নতুন চ্যাট হলে আগে স্কিলটা বাছুন। সাথে দিন আপনার সেভ করা `SPEC.md` আর GitHub-এর `MISTAKES.md`। GitHub-এর `SPEC.md` দেবেন না, ওটাতে টেস্টগুলো নেই।

Claude নতুন `SPEC.md` আর ছোট একটা প্রম্পট দেবে। Muse শুধু নতুন আর বদলানো অংশ বানাবে।

## ১০. রিসেট, বা নতুন Muse

**কম্পিউটার রিসেট হলে** Muse নিজেই টুল আর প্রজেক্ট ফিরিয়ে আনে। তবু থেমে থাকলে লিখুন:

```text
Run ~/workspace/bin/ready.sh, then go on with notes until next.py says FINISHED.
```

**নতুন Muse অ্যাকাউন্ট হলে** আগে ৪ নম্বরের সেটিংস ঠিক করুন, তারপর এটা দিন:

```text
1. Run: git clone --depth 1 https://github.com/almazid-shisir/ohmymuse ~/workspace/ohmymuse
2. Run ~/workspace/ohmymuse/scripts/websites.sh and wait for my answers to the cards.
3. Run ~/workspace/ohmymuse/scripts/bootstrap.sh and show me each link and code.
4. Run ~/workspace/bin/login.sh wait, then ~/workspace/bin/sync.sh restore <আপনার GitHub নাম>/notes
5. Read ~/AGENTS.md. Load the beast-build skill, add its hook and its hourly job, and go on with notes until next.py says FINISHED.
```

## কী দেখছেন, মানে কী, কী করবেন

| যা দেখছেন | মানে | যা করবেন |
|---|---|---|
| `NOT OPEN: ...` | ওই সাইটের অনুমতি বাকি | কার্ডে স্থায়ী Allow, তারপর **ক** |
| GitHub কোড নিচ্ছে না | কোডের সময় শেষ | **খ** |
| `quota exceeded` | Context7-এর ফ্রি সীমা শেষ | **খ**, তারপর Context7-এ লগইন |
| `NOT READY` | কোনো টুল ঠিকমতো বসেনি | **গ** |
| `you already have another project` | ওই নামে আপনার অন্য প্রজেক্ট আছে | অন্য একটা নাম দিন |
| `muse.md` অনেকক্ষণ একই রকম | বড় কাজ চলছে, থেমে গেছে, বা সপ্তাহের টোকেন শেষ | টোকেন থাকলে ১০ নম্বরের প্রথম লেখাটা দিন |
| `Paused` | আপনি থামিয়েছিলেন | ৭ নম্বরের "আবার চালাতে" |
| `FLAGGED` | Muse-এর সেফটি চেক একটা এজেন্টকে থামিয়েছে | Muse জিজ্ঞেস করবে, হ্যাঁ বা না বলুন। না বুঝলে Claude-কে দেখান। |
| লাল `gate` বা `judge` | পরীক্ষা পাস হয়নি | অপেক্ষা করুন, Muse ঠিক করবে |
| `02-write: ...` ধরনের pull request | বানানোর একটা ছোট অংশ | হাত দেবেন না, Muse নিজে Merge করে |
| `judge` আসছেই না | GitHub-এর ফ্রি মিনিট শেষ | কিছু না, একই পরীক্ষা Muse-এর কম্পিউটারে চলে। শেষ রিভিউতে Claude-কে টেস্টগুলোও চালাতে বলুন। |
| কোড সেভ হচ্ছে কি না সন্দেহ | প্রায় প্রতি মিনিটে সেভ হওয়ার কথা | **ঘ** |

**ক**
```text
Allow দিয়েছি। websites.sh আবার চালাও।
```
**খ**
```text
Run ~/workspace/ohmymuse/scripts/login.sh and show me its links and codes.
```
**গ**
```text
Read ~/workspace/.ohmymuse/ready.log, fix the cause, and run ~/workspace/bin/ready.sh again.
```
**ঘ**
```text
Run ~/workspace/bin/sync.sh status and tell me what it says.
```

## কৌশল

- **ছোট দিয়ে শুরু করুন।** প্রথম অ্যাপ এক-দুই স্ক্রিনের হোক।
- **বড় আইডিয়া ভার্সনে ভাগ করুন।** Claude-কে লিখুন:

  ```text
  সবচেয়ে ছোট কোন ভার্সনটা মানুষ সত্যি ব্যবহার করবে? বাকিটা Not included-এ রাখো।
  ```

- **`held-back-checks.md` লুকিয়ে রাখুন।** এজেন্ট যে টেস্ট দেখে, শুধু সেটা পাস করার মতো কোড লিখে ফেলতে পারে। লুকানো পরীক্ষায় সেটা ধরা পড়ে।
- **Claude-কে একবারে একটা প্রশ্ন করুন।** উত্তর পরিষ্কার হয়।
- **Claude-এর সময় বাঁচান।** কোড লেখে Muse। Claude-কে দিন শুধু আলোচনা, প্ল্যান আর শেষ রিভিউ। নতুন প্রজেক্টে নতুন চ্যাট খুলুন।
- **GitHub-এর মিনিট বাঁচান।** ফ্রি অ্যাকাউন্টে private প্রজেক্টের জন্য মাসে প্রায় ২,০০০ মিনিট। প্রতিটা অংশ আর প্রতিটা সংশোধনের পর পরীক্ষা চলে। তাই ভার্সন ছোট আর প্ল্যান পরিষ্কার রাখুন।
- **GitHub-এ টাকা কাটা ঠেকান।** সেখানে কার্ড যোগ করা থাকলে **Billing → Budgets and alerts**-এ Actions-এর বাজেট ০ ডলার দিন আর "Stop usage when budget limit is reached" চালু করুন।

Muse-কে এই কথাগুলো লিখলে সে বোঝে:

| লিখুন | সে যা করবে |
|---|---|
| `progress check` | কাজ না থামিয়ে বলবে কী শেষ, কী চলছে, কী বাকি |
| `away mode` | কিছু জিজ্ঞেস না করে প্রশ্নগুলো জমিয়ে রাখবে |
| `self-audit` | নিজের প্রতিটা দাবি কোডের সাথে মিলিয়ে দেখবে |
| `polish rounds` | নতুন চোখে দেখে দুইবার পর্যন্ত আরও সুন্দর করবে |
| `change only this` | যেটা বলবেন শুধু সেটাই বদলাবে |

কোন ভাষায় বানাবেন:

| ভাষা | কখন |
|---|---|
| Rust | বড় সফটওয়্যার, যেটা অনেক দিন চলবে |
| TypeScript | ব্রাউজারের এমন পেজ, যেখানে অনেক কিছু ঘটে |
| Python | ছোট স্ক্রিপ্ট আর ডেটার কাজ |
| Blood | শুধু পরীক্ষা করে দেখতে। ভাষাটা নতুন, প্রায়ই বদলায়। |
