# Copilot Support — End-User Responses
**Date:** 2026-08-13  
**Prepared by:** DWP Engineer

---

## Ticket 1 — Board pack not summarised by Copilot

**To:** Finance Lead  
**Subject:** Copilot and the Q3 board pack — why it can't summarise it

Hi,

Thank you for getting in touch. We've looked into why Copilot isn't able to summarise the Q3 board pack even though you can open it normally.

The most likely reason is that the file has a security classification applied to it (you may see a label such as "Highly Confidential" in the document header or footer). These labels protect sensitive documents by restricting what tools — including Copilot — are allowed to do with the content. Being able to open and read a file yourself does not automatically mean Copilot is permitted to extract and summarise it; those are separate permissions controlled by our data protection settings.

**What happens next:**
- We will check the security label applied to the board pack and confirm whether your account has the rights needed for Copilot to process it.
- If the label is too restrictive for your legitimate use case, we will raise this with the document owner and the compliance team to review.
- We will update you within one business day.

In the meantime, you can still read and summarise the document manually. We're sorry for the inconvenience.

---

## Ticket 2 — Copilot in Outlook doesn't know about recent emails

**To:** New Hire  
**Subject:** Copilot in Outlook — expected behaviour for new accounts

Hi, and welcome to the team!

Thank you for raising this. The good news is that nothing is broken — this is expected behaviour for brand-new accounts.

When a new Microsoft 365 account is created, it takes between **24 and 72 hours** for your emails, calendar, and other content to be fully indexed so that Copilot can reference them. Until that indexing is complete, Copilot will appear to have little awareness of your recent activity.

**What happens next:**
- No action is needed from you. The indexing process runs automatically in the background.
- Please try Copilot again tomorrow. By then it should have a full picture of your inbox and calendar.
- If Copilot still seems unaware of your emails after 72 hours, please reply to this message and we will investigate further.

---

## Ticket 3 — "I don't have access to that content" on a salary spreadsheet

**To:** HR Manager  
**Subject:** Copilot access to the salary review spreadsheet

Hi,

Thank you for reporting this. The message "I don't have access to that content" is not an error — it is Copilot correctly respecting the security controls on that file.

Salary review documents are classified as highly sensitive and are protected so that only authorised people can open them, and so that tools like Copilot are only allowed to process them under specific conditions. This is intentional and is part of how we protect confidential HR data.

**What happens next:**
- We will check whether your account has the correct access rights for Copilot to work with this file given your role.
- If your access should allow this, we will work with the compliance team to adjust the settings.
- We will come back to you within one business day with an update.

If you need the information urgently, you can open the spreadsheet directly in Excel — your existing access to read the file is not affected by this Copilot restriction.

---

## Ticket 4 — Copilot can't find a contract shared via a link from another company

**To:** Sales Rep  
**Subject:** Copilot and files shared from external organisations

Hi,

Thank you for getting in touch. We've looked into why Copilot can't find the client contract that was shared with you.

The reason is a fundamental boundary of how Copilot works: it can only search and reference files that are stored within our own company's Microsoft 365 environment. When a file is shared with you from another organisation via a guest link, it remains stored in *their* system — our Copilot has no way to reach across into their environment, even if you can access the file through a browser.

**What happens next:**
- If you regularly need to work with this contract, the best option is to ask the client to send you a copy to save into our own SharePoint or OneDrive. Once it is in our environment, Copilot will be able to find and reference it.
- If saving a copy is not appropriate due to the nature of the document, we can discuss alternative options with you.
- Please let us know if you would like help with either of these.

---

## Ticket 5 — Copilot stopped working for the whole Finance team

**To:** IT Admin  
**Subject:** Finance team Copilot outage — investigation update

Hi,

Thank you for flagging this quickly. A group-wide outage that appeared overnight suggests either a licence configuration change or a service issue, and we are treating this as a priority.

**What we are checking right now:**
1. The Microsoft 365 Service Health dashboard for any active Copilot incidents affecting our tenant
2. The Copilot licence assignments for the Finance group to confirm they are still in place and correctly configured

**What happens next:**
- We will update you within the hour with initial findings.
- If a licence assignment has been disrupted, we can restore it quickly and users should be back online within 30 minutes of the fix being applied.
- If a Microsoft service incident is confirmed, we will monitor the Service Health dashboard and communicate an estimated resolution time as soon as Microsoft publishes one.

We will keep you informed as we work through this.

---

## Ticket 6 — Copilot surfaced a file that wasn't expected

**To:** Manager  
**Subject:** Copilot showing a file from a folder you'd forgotten about

Hi,

Thank you for letting us know about this — it is actually a useful and important report, even though it may feel surprising.

Copilot did not do anything wrong here. It surfaced the file because your account has permission to access that folder, most likely from a permission set up some time ago that you had forgotten about. Copilot will always show you content you are authorised to see — it does not create access, it simply makes existing access more visible.

However, if you do not expect to have access to that folder, it is worth reviewing whether that access is still appropriate.

**What happens next:**
- We would like to carry out a quick review of your SharePoint permissions to confirm what you currently have access to.
- If any access looks out of place, we will work with the relevant folder owner to tidy it up.
- No immediate action is needed from you — we will reach out to arrange the review.

Thank you again for flagging this. Reports like this help us keep our data access well-managed.

---

## Ticket 7 — Copilot only gives generic answers, not using internal content

**To:** Analyst  
**Subject:** Copilot not referencing internal SharePoint content

Hi,

Thank you for raising this. When Copilot gives only generic answers and does not reference your internal documents, it usually means one of two things: the content is not yet fully indexed, or Copilot does not currently have access to the sites where that content is stored.

**A quick test to try:** Go to the Microsoft 365 search bar (at the top of SharePoint or Office.com) and search for a specific document you would expect Copilot to know about. If standard search cannot find it either, this confirms the issue is with indexing or access — not with Copilot itself.

**What happens next:**
- Please try the search test above and let us know the result.
- If search finds the document but Copilot does not, we will investigate the Copilot grounding configuration for your account.
- If search also cannot find it, we will check your SharePoint site access and the indexing status of those sites.
- Either way, please reply with what you find and we will take it from there.

---

## Ticket 8 — Copilot in Outlook can't see the shared mailbox calendar

**To:** Executive Assistant  
**Subject:** Copilot and shared mailbox calendars — current limitation

Hi,

Thank you for raising this. We have looked into why Copilot in Outlook cannot see the shared mailbox calendar that you manage on behalf of your director.

This is a **known current limitation** of Microsoft 365 Copilot. At present, Copilot in Outlook works within the context of your own personal mailbox and calendar only. It is not able to look into shared mailboxes or calendars where you have delegate access, even if you use those mailboxes regularly as part of your role. This is a Microsoft product boundary, not a configuration problem on our side.

**What happens next:**
- We have logged this as a known limitation affecting your role so we can track it.
- Microsoft is actively developing Copilot's capabilities, and delegate/shared mailbox support is an expected future improvement. We will notify you when this becomes available.
- In the meantime, you will need to check the shared mailbox calendar directly in Outlook as you do today for any scheduling tasks that involve your director's calendar.

We are sorry this does not resolve the issue immediately, but we wanted to give you a clear and honest picture of where things stand.
