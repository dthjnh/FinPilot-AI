# AI Expense Tracker

A SwiftUI iOS app that uses OpenAI to parse natural language expense input and provide Vietnamese-language financial insights via chatbot.

---

## Project Structure

```
Manage Finance/
├── AIExpenseTrackerApp.swift          # App entry point
├── ContentView.swift                  # Root TabView
│
├── Persistence/
│   ├── PersistenceController.swift    # Core Data stack
│   └── ExpenseModel.xcdatamodeld.xml  # ⚠️ See setup below
│
├── Models/
│   └── ExpenseModels.swift            # Category enum, ChatMessage, helpers
│
├── Services/
│   └── AIService.swift                # OpenAI API calls (parse + chat)
│
├── ViewModels/
│   ├── ExpenseViewModel.swift         # Add/save/delete logic
│   └── ChatViewModel.swift            # Chat message history + AI call
│
└── Views/
    ├── AddExpenseView.swift           # Screen 1: natural language input + AI parse
    ├── DashboardView.swift            # Screen 2: charts, stats, breakdown
    ├── ChatbotView.swift              # Screen 3: chat with AI about spending
    └── SettingsView.swift             # Screen 4: API key, data management
```

---

## Setup in Xcode

### 1. Create the Xcode project

1. Open Xcode → **File > New > Project**
2. Choose **iOS > App**
3. Set:
   - Product Name: `AIExpenseTracker`
   - Interface: **SwiftUI**
   - Language: **Swift**
   - ✅ Use Core Data
4. Click **Create**

### 2. Add the Core Data model

Xcode auto-creates a `.xcdatamodeld` file. Open it and:

1. **Rename** the default entity to `ExpenseEntity`
2. Add these attributes:

| Attribute | Type   | Optional |
|-----------|--------|----------|
| id        | UUID   | No       |
| rawText   | String | Yes      |
| amount    | Double | No (default: 0) |
| category  | String | No (default: "Other") |
| date      | Date   | No       |
| note      | String | Yes      |

3. In the Data Model inspector, set **Codegen** to `Class Definition`
4. **Build** the project (⌘B) so Xcode generates `ExpenseEntity`

### 3. Add all Swift files

Copy every `.swift` file from this project into your Xcode project, maintaining the folder structure (create Groups in Xcode to match).

**Delete** the placeholder `ContentView.swift` Xcode auto-generated and replace with the one provided.

### 4. Enable Charts framework

The Dashboard uses Apple's Charts framework (iOS 16+). In your target:

- **General > Minimum Deployments**: set to **iOS 16.0** or later
- Charts is built-in — no package needed.

### 5. Run the app

Build and run on a simulator or real device (iOS 16+).

---

## Configuration

### OpenAI API Key

1. Launch the app
2. Tap the **Settings** tab
3. Paste your OpenAI API key (`sk-...`)
4. The key is saved in `UserDefaults` on-device

To get a key:
- Visit [platform.openai.com](https://platform.openai.com)
- Go to **API keys → Create new secret key**

**Note:** The default model is `gpt-4o-mini` (fast and cheap). Change the `model` property in `AIService.swift` if needed.

---

## Features

### Screen 1 — Add Expense
- Type in Vietnamese or English: `"ăn phở 50k"`, `"grab 35000"`, `"mua đồ shopee 299k"`
- Tap **AI Parse** → OpenAI extracts amount & category
- Review the parsed result card
- Tap **Save Expense** to store in Core Data

### Screen 2 — Dashboard
- Toggle between 7-day / month / all time views
- Bar chart of daily spending
- Donut chart + horizontal bar breakdown by category
- Top 5 largest transactions

### Screen 3 — AI Chat
- Quick suggestion chips for common questions
- Ask in Vietnamese about your spending habits
- AI responds with personalized, data-driven answers
- Animated typing indicator while waiting

### Screen 4 — Settings
- Securely enter / reveal API key
- View total transaction count & spend
- Delete all data with confirmation

---

## AI Prompts

**Expense parser** (returns JSON only):
```
Extract amount and category from: "{user_input}"
Return ONLY: {"amount": <number>, "category": "<Food|Transport|Shopping|Bills|Other>"}
```

**Chatbot** (Vietnamese, short answers):
```
[Spending data JSON as context]
Question: {user_question}
Answer in Vietnamese, short and clear.
```

---

## Supported Categories

| Category  | Vietnamese | Icon         |
|-----------|-----------|--------------|
| Food      | Ăn uống   | fork.knife   |
| Transport | Di chuyển | car.fill     |
| Shopping  | Mua sắm   | bag.fill     |
| Bills     | Hóa đơn   | doc.text.fill|
| Other     | Khác      | ellipsis.circle.fill |

---

## Requirements

- Xcode 15+
- iOS 16.0+
- OpenAI API key (with billing enabled)
- Internet connection for AI features

---

## Future Improvements

- [ ] Backend sync (Node.js / Vapor)
- [ ] User authentication
- [ ] Receipt photo scanning (Vision + OCR)
- [ ] Voice input (Speech framework)
- [ ] Budget goals & alerts
- [ ] Export to CSV
- [ ] Widget for quick expense entry
