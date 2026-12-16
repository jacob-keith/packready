<p align="center">
  <img src="https://raw.githubusercontent.com/jacob-keith/packready/flutterflow/assets/images/app_launcher_icon.png" alt="Stow app icon" width="140" />
</p>

<h1 align="center">Stow</h1>
<p align="center"><strong>Pack smarter. Stay prepared.</strong></p>
<p align="center">An AI-powered packing and organization companion for travel, everyday activities, and outdoor adventures.</p>

<p align="center">
  <a href="https://app.stowapp.app/">Website</a> ·
  <a href="https://stowapp.app/">Launch Web App</a> ·
  <a href="https://github.com/jacob-keith/packready/wiki">Developer Wiki</a>
   · <a href="docs/USER_GUIDE.md">User Guide</a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-02569B?logo=flutter&amp;logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Dart-0175C2?logo=dart&amp;logoColor=white" alt="Dart" />
  <img src="https://img.shields.io/badge/Firebase-DD8500?logo=firebase&amp;logoColor=white" alt="Firebase" />
  <img src="https://img.shields.io/badge/FlutterFlow-6750A4?logoColor=white" alt="FlutterFlow" />
</p>

---

## Overview

Stow (formerly PackReady) helps users prepare for activities and trips without relying entirely on memory. It combines personalized packing lists, reusable activity templates, AI-assisted planning, weather information, reminders, and packing history in one application.

Developed collaboratively for **CSC305: Software Engineering at the University of Rhode Island (Fall 2026)**, Stow applies full-stack development, user-centered design, Agile Scrum, version control, and software quality assurance to a real-world organization problem.

### Why Stow?

Our user research found that 24 of 31 respondents packed from memory, while 19 of 31 identified excessive setup effort as a concern. Stow addresses these findings through accessible checklist creation, optional AI assistance, and reusable packing templates. See our [user research](docs/UserResearch.md).

## Core Features

| Feature | Description |
| --- | --- |
| AI Packing Assistant | Intelligent packing recommendations and assisted planning. |
| Packing Lists | Create, customize, and check off items as you prepare. |
| Activity Templates | Build reusable checklists for recurring activities. |
| Weather Insights | Incorporate weather information into packing decisions. |
| Calendar & Reminders | Organize upcoming activities and packing reminders. |
| Profile & Preferences | Personalize the application and manage settings. |
| Packing History | Revisit previous packing lists and activities. |
| Help Center | Access FAQs and feature-specific user guides. |
| Connections & Sharing | Manage connections and share supported packing content. |
| Demo Subscription Plans | Demonstrate Free and Premium feature entitlements. |

## Application Preview

Explore Stow's interface, designed around intelligent planning,
personalized organization, and efficient packing.

<table>
  <tr>
    <th>Home Dashboard</th>
    <th>Calendar</th>
    <th>Connections</th>
  </tr>
  <tr>
    <td align="center">
      <img src="https://raw.githubusercontent.com/jacob-keith/packready/flutterflow/docs/res/images/home.jpg" width="240" alt="Home Dashboard" />
    </td>
    <td align="center">
      <img src="https://raw.githubusercontent.com/jacob-keith/packready/flutterflow/docs/res/images/calendar.jpg" width="240" alt="Calendar" />
    </td>
    <td align="center">
      <img src="https://raw.githubusercontent.com/jacob-keith/packready/flutterflow/docs/res/images/connections.jpg" width="240" alt="Connections" />
    </td>
  </tr>
  <tr>
    <td align="center">Weather and packing progress</td>
    <td align="center">Activity and trip scheduling</td>
    <td align="center">Connections and sharing</td>
  </tr>
  <tr>
    <th>Reminders</th>
    <th>Packing History</th>
    <th>Help Center</th>
  </tr>
  <tr>
    <td align="center">
      <img src="https://raw.githubusercontent.com/jacob-keith/packready/flutterflow/docs/res/images/reminders.jpg" width="240" alt="Reminders" />
    </td>
    <td align="center">
      <img src="https://raw.githubusercontent.com/jacob-keith/packready/flutterflow/docs/res/images/history.jpg" width="240" alt="Packing History" />
    </td>
    <td align="center">
      <img src="https://raw.githubusercontent.com/jacob-keith/packready/flutterflow/docs/res/images/help-center.jpg" width="240" alt="Help Center" />
    </td>
  </tr>
  <tr>
    <td align="center">Smart reminder suggestions</td>
    <td align="center">Saved trips and packing statistics</td>
    <td align="center">User guides and FAQs</td>
  </tr>
</table>

<p align="center">
  <a href="https://stowapp.app/">
    <strong>Explore Stow Live</strong>
  </a>
</p>

## Getting Started

Access the [Stow web application](https://stowapp.app/) to get started.

1. Sign in or create an account.
2. Complete your profile and preferences.
3. Create a packing list or choose an activity template.
4. Review your items and check them off as you pack.
5. Explore history, reminders, and the Help Center.

For AI-assisted planning, activate the appropriate demo plan and enable AI Suggestions in Settings.

## Technology Stack

| Layer | Technologies |
| --- | --- |
| Frontend | Flutter, Dart, FlutterFlow |
| Backend | Firebase Authentication, Cloud Firestore, Cloud Functions |
| Integrations | AI services, weather and calendar integrations |
| Testing | Multi-device emulators, Firebase Test Lab, Robo testing |
| Project Management | Git, GitHub, GitHub Projects, Agile Scrum |
| Product Evaluation | HEART framework, Firebase Analytics, A/B test design |

## System Architecture

```mermaid
flowchart TD
    U[User] --> A[Stow - Flutter / Dart]
    A --> B[Firebase Authentication]
    A --> C[Cloud Firestore]
    A --> D[Cloud Functions]
    A --> E[Weather and Calendar Integrations]
    D --> F[AI Services]
```

## Repository Structure

```text
lib/        Application screens, components and custom code
firebase/   Firebase configuration, rules and Cloud Functions
assets/     Application branding and resources
android/    Android platform project
ios/        iOS platform project
web/        Web platform project
test/       Flutter test setup
docs/       Project documentation
```

## Project Documentation

| Resource | Description |
| --- | --- |
| [Developer Wiki](https://github.com/jacob-keith/packready/wiki) | Technical documentation |
| [User Guide](docs/USER_GUIDE.md) | Step-by-step application instructions, FAQs and troubleshooting |
| [User Research](docs/UserResearch.md) | Survey findings and design decisions |
| [User Personas](docs/PERSONAS.md) | Target audiences and user needs |
| [Business Plan](docs/BUSINESSPLAN.md) | Lean Canvas and business strategy |
| [Metrics](docs/METRICS.md) | HEART framework and analytics |
| [A/B Testing](docs/ABTEST.md) | Experiment hypotheses and evaluation plans |
| [Test Cases](docs/TESTCASES.md) | User story testing documentation |
| [Code of Conduct](docs/code_of_conduct.md) | Team collaboration practices |

## Development Workflow

Stow was developed through Agile Scrum using user stories, acceptance criteria, sprint planning, and a GitHub Projects Kanban board.

- **main:** Consolidated integration branch.
- **flutterflow:** Generated FlutterFlow source and integration branch.
- **Development:** Environment for feature development and testing.
- **Production:** Environment for release preparation and deployment.

The project retains original PackReady internal identifiers for compatibility following the Stow rebrand.

### Local Development

With a compatible Flutter SDK installed, clone the repository and run:

```bash
flutter pub get
flutter analyze
flutter run -d chrome
```

Firebase and external service configurations must be appropriate for the target environment. Review exported Firebase rules and Cloud Functions before deploying them.

## Testing & Quality Assurance

The project's testing process includes user story test cases, manual device testing, and Firebase Test Lab exploration.

See the [Test Cases documentation](docs/TESTCASES.md) for individual user story testing resources.

The repository includes a starter Flutter test setup. Planned metrics and A/B experiments are documented separately from verified test results.

## Project Status

Stow is a student-developed application prepared for CSC305 final project evaluation. Demo subscriptions are intended to showcase feature access rather than live commercial billing.

## Contributors

Developed by the Stow project team at the University of
Rhode Island as part of CSC305: Software Engineering.

| Team Member | Role |
|---|---|
| Jacob Keith | Scrum Master & Software Developer |
| Andrew Dawson | Development Team Member |
| Mason Corbett | Development Team Member |
| Proseth Sokha | Development Team Member |

[View all repository contributions](https://github.com/jacob-keith/packready/graphs/contributors)

---

<p align="center"><strong>Stow</strong> · University of Rhode Island · CSC305 · Fall 2026</p>
