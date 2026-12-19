# Stow — User Guide

**Pack smarter. Stay prepared.**

Stow helps you organize packing lists for travel, gym visits, camping and everyday activities. Create your own checklists, reuse templates, track packing progress and explore AI-assisted recommendations, weather insights and reminders.

[Launch Stow](https://stowapp.app/) · [Product website](https://app.stowapp.app/) · [Developer documentation](https://github.com/jacob-keith/packready/wiki)

## Contents

- [Getting started](#getting-started)
- [Home dashboard](#home-dashboard)
- [Creating and managing packing lists](#creating-and-managing-packing-lists)
- [Activity templates](#activity-templates)
- [Stow AI](#stow-ai)
- [Calendar and weather](#calendar-and-weather)
- [Reminders](#reminders)
- [Packing history](#packing-history)
- [Connections and sharing](#connections-and-sharing)
- [Settings and demo plans](#settings-and-demo-plans)
- [Help Center and troubleshooting](#help-center-and-troubleshooting)

## Getting started

1. Open [stowapp.app](https://stowapp.app/) on a supported browser or device.
2. Sign in with **Google**, or enter your email and password and select **Login**. To create an account, select **Sign Up**, enter your email and password, confirm your password and select **Sign Up**, then open the verification link sent to your email before logging in.
3. If **Profile Setup** appears, enter a **Display Name**. You can also choose **Preferred Activities** and set a default reminder time.
4. Select **Submit** to continue to Home, or **Skip for now** to finish later.

You do not need to use AI to create a packing list. Manual packing tools are available on the Free plan.

## Home dashboard

<p align="center"><img src="res/images/home.jpg" alt="Stow Home dashboard showing a trip timeline, forecast and packing progress" width="300" /></p>

Home brings your upcoming trips and packing progress together. Use **Activities**, **History** or **Templates** at the top of the page to browse your saved information.

- Swipe through the trip timeline or select a date with a scheduled activity.
- Review the trip name, date, available forecast and packed-item count.
- Check off items as you pack them. The progress indicator reflects your completion.
- Select the trip name or the arrow beside it to open its packing list.

The bottom navigation provides access to **Home**, **Create**, **Reminders**, **Calendar**, **AI** and **Connections**. Use the profile icon or settings gear to manage your account.

## Creating and managing packing lists

### Create a list

<p align="center"><img src="res/images/create.png" alt="Create packing list with Gym selected, the Custom tab and Continue" width="300" /></p>

1. Select **Create** from the bottom navigation.
2. Choose **Gym**, **Travel** or **Camping** for a starter list, or **Custom** to create your own.
3. For a custom list, enter an **Item name** and select **Add** for each item.
4. Select **Continue**, then under **Details & schedule**, enter an **Activity name**, such as Weekend camping. Add a **Location** if you want a weather forecast.
5. Choose a future date and time. Select **One-time** or **Recurring tag**. The recurring tag labels the activity without automatically scheduling future activities.
6. Select **Create Activity** to open your packing list.

### Pack and edit

Open your packing list from Home, **Activities** or **History**. Select an item to check it off and select it again to uncheck it.

Select **Edit** to update the activity details or packing items. Under **Packing items**, select an item to rename it or select **Add item** to enter a new one. Enter the item name and select **Done**. Select the × beside an item to remove it. Select **Save Changes** when finished. Review all remaining essentials before leaving.

To remove an unwanted list, open it and select **Delete list**, then confirm. Deleting an activity removes its checklist; previously queued alerts may still arrive. Review reminder settings separately if needed.

## Activity templates

Templates save frequently used groups of items so you can prepare for repeat activities without starting from scratch.

1. Select **Templates** on Home.
2. Select **Use** beside a saved template.
3. Check off items as you pack, or scroll down to **Create an activity from this template**.
4. Enter an activity name, choose a future date and time and review the **Repeat** options.
5. Select **Create activity**.

To edit the reusable template itself, open the template, select **Edit**, make your changes and select **Save checklist**.

To create a reusable template, select **Create** and choose a starter list or **Custom**. Select **Create template** instead of **Continue**. Enter a **Checklist name** and review your items. To add an item, enter its name and an optional detail, then select **+ Add item**. Select **Save checklist** when finished.

For example, a gym template might include training shoes, a towel, a water bottle and workout clothes. A camping template might include a sleeping bag, flashlight and other outdoor essentials.

The Free demo plan includes up to three packing template slots. Premium demo plans are presented as allowing unlimited template slots. Availability depends on the deployed build and backend configuration.

## Stow AI

Stow AI helps draft packing lists and make changes based on natural-language instructions. AI features require an active Premium demo plan and the **AI Suggestions** setting to be enabled.

1. Open **Settings > Subscription Plan** and select **Select Plan** under **Premium Monthly** or **Premium Yearly**.
2. Return to Settings and enable **AI Suggestions**.
3. Select **AI** in the bottom navigation. If the tutorial appears, follow it or select **Skip**.
4. Describe what you need in **AI search**, including dates, destination, activities and any special requirements. You can also use the microphone to record your request.
5. Select **Run**. If Stow asks a follow-up question, enter your answer and select **Run** again.
6. On **Confirm AI plan**, expand each entry to review the proposed activities, dates, items and any deletions.
7. Select **Apply Changes** to accept the plan. To revise your request, select **Back**, make your changes and select **Run** again.

<p align="center"><img src="res/images/confirm-ai-plan.png" alt="Confirm AI plan showing a draft checklist, its activity, Back and Apply Changes" width="300" /></p>

Under **Recent Requests**, select **Use prompt** to reuse a previous request. Select **Undo** when available to reverse changes made by that request.

You can also generate a checklist by selecting **Create > AI Draft**. Describe what you need and select **Generate draft**. Review and edit the suggested items before saving.

### Example prompts

| Goal | Example prompt |
| --- | --- |
| Plan a trip | Create a packing list for a three-day winter camping trip in Vermont. |
| Prepare for a routine | Create a checklist for my Friday gym visit. |
| Limit the list | Give me five essential items for a beach day. |
| Refine suggestions | Remove electronics and add life jackets. |

AI suggestions can be incomplete or inaccurate. Always verify essential equipment, travel requirements and weather independently. Do not rely on generated recommendations as your only preparation checklist.

## Calendar and weather

<p align="center"><img src="res/images/calendar.jpg" alt="Stow calendar displaying a scheduled activity and packing status" width="300" /></p>

### Calendar

Select **Calendar** to view scheduled activities and their packing progress. Choose a date to view its schedule, or select **Today** to return to the current date.

Select **Calendars** to choose which calendars appear, including the built-in **Example Calendar**. To add your own, select **Connect Google Calendar** and follow the sign-in prompts, or paste a public iCloud calendar link into **Apple Calendar public link** and select **Add calendar**, then select **Done**. Only connect calendars you have permission to access. Keep your calendar links private. Anyone with a public link may be able to view your calendar.

To create a packing list for an event, open the event and select **Create packing list** (or **Create a series packing list** for a repeating event). Enter each item and an optional detail, select **+ Add item**, then select **Create Activity**. Reopen the event anytime to open its linked packing list.

### Weather

Enable **Weather Integration** in Settings. Where available, Home displays a forecast associated with the selected trip and its location. Enter an accurate destination when creating your activity.

Forecasts can be unavailable for ambiguous locations, distant dates or network failures. Check your destination and try again if weather information is missing. Forecasts can change; verify conditions before departure.

## Reminders

<p align="center"><img src="res/images/reminders.jpg" alt="Stow Reminders screen with smart suggestions for upcoming activities" width="300" /></p>

Select **Reminders** in the bottom navigation.

1. Select **New**, then **Choose an activity**.
2. Select **Choose date and time** to pick a future reminder time, and add an optional note.
3. Select **Save** and check **Upcoming Alerts** to review your reminder.

You can also select **Remind me** under **Smart Suggestions** to automatically schedule a reminder one day before your activity. If that time has already passed, you will be prompted to choose another time.

Enable daily reminders in Settings if desired. Notification delivery depends on device permissions, platform support and backend scheduling. If an activity changes or is deleted, review any reminders associated with it.

## Packing history

<p align="center"><img src="res/images/history.jpg" alt="Stow History screen showing saved trips, tracked items and packing status" width="300" /></p>

Select **History** from Home to access saved trips and packing statistics. You can filter by activity type, select an individual trip and review its packing list. Use previous activities as a reference when preparing for similar trips in the future.

History can show upcoming, incomplete and completed activities, not only past trips. A completed packing list indicates that its items were checked off; it does not necessarily mean the trip has already taken place.

## Connections and sharing

Select **Connections** to view your tag under **Your tag**, manage connections and review requests. Under **Add connection**, enter the other person's tag (such as `Name#1234`) and select **Send request**. Open **Requests** to **Accept** or **Decline** incoming requests, or **Cancel** one you sent.

To share a packing list, open it, select **Share** and choose an accepted connection. Premium users can also select **Share by Text** and **Copy text** to paste the list into a message. To copy a shared activity, open that connection, find **Shared with you** and select **+** beside the activity. To schedule the copy so it appears on Home, open it from **Activities**, select **Edit**, enable **Set a date**, choose a date and time and select **Save Changes**.

The Free demo plan lists sharing with one person, and Premium demo plans list unlimited sharing. Some live sharing features may be unavailable in the current demo.

## Settings and demo plans

Open the settings gear from Home to manage your preferences.

| Setting | Purpose |
| --- | --- |
| Subscription Plan | View and activate available demonstration plans. |
| Daily Reminders | Control daily reminder preferences. |
| Dark Mode | Change the application's appearance. |
| Weather Integration | Enable or disable weather information. |
| AI Suggestions | Enable or disable AI assistance when Premium access is active. |
| Current Location | View your current location if you have allowed location access on your device. |
| Help Center | Open user guides and frequently asked questions. |

The CSC305 demonstration includes **Free Tier**, **Premium Monthly** and **Premium Yearly** options. The displayed prices are for demonstration only. No payment is taken.

To check when your Premium plan expires or switch back to Free, open **Settings > Subscription Plan** and scroll down. Select **Cancel Subscription** to end Premium access. This also turns off **AI Suggestions**.

## Help Center and troubleshooting

<p align="center"><img src="res/images/help-center.jpg" alt="Stow Help Center with four help topics and expandable FAQs" width="300" /></p>

Open **Settings > Help Center** for built-in guides on Getting Started, Packing Lists, Packing History and AI Assistant. Expand a frequently asked question to read its answer.

### Frequently asked questions

**Is Stow only for travel?** No. Stow supports everyday activities, gym visits, camping and other occasions.

**Do I need internet access?** Features such as AI recommendations, weather information and account synchronization require an active internet connection.

**Can I access my data across devices?** Sign in to the same account on supported devices to access account-associated information. Synchronization depends on connectivity and backend availability.

**Are AI recommendations always accurate?** No. Review and adapt generated items to your actual needs.

### Common problems

| Problem | What to try |
| --- | --- |
| Cannot sign in | Check your email, password and internet connection (or sign in with **Google** if you registered that way). To resend the verification email, enter your email and password and select **Resend verification email**. To reset your password, enter your email and select **Forgot Password**. |
| List does not save or reopen | Verify that you are signed in to the same account, reconnect and retry. Avoid repeatedly submitting a list before checking whether it was saved. |
| AI is unavailable | Confirm that Premium demo access is active and AI Suggestions is enabled. Check connectivity and retry. |
| Weather does not appear | Enable Weather Integration, check the destination spelling and verify that the date is within the available forecast range. |
| Template cannot be created | Check your plan's template limit and internet connection. If saving still fails, return to **Create** and use **Continue** to make a regular packing list instead. |
| Reminder does not arrive | Check reminder settings, notification permissions, scheduling details and platform support. |
| Sharing fails | Make sure the other person accepted your connection request, and check your plan's sharing limit and internet connection. If in-app sharing is unavailable, Premium users can use **Share by Text** instead. |

If a problem persists, record the screen, steps to reproduce it and any error message. Report the issue through the project's [GitHub Issues](https://github.com/jacob-keith/packready/issues), if appropriate. Do not include passwords, private calendar feed links or personal information in a public report.

---

**Release note:** Stow is a student-developed pre-release application for CSC305: Software Engineering at the University of Rhode Island. This guide describes the December 2026 application design and source implementation. Feature availability may vary by deployed version, device and backend configuration.

[Return to the top](#stow--user-guide) · [Launch Stow](https://stowapp.app/)
