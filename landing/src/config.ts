// The two calls to action. Both are PLACEHOLDERS until the team decides where they go.

// "Try the demo". '#demo' scrolls to the live demo on this page.
// TODO: replace with the hosted demo URL once one is agreed.
export const DEMO_URL: string = '#demo';

// "Pilot with your madrasa". Leave empty until there is a real contact
// (for example a mailto: address or a form URL). While it is empty the
// button scrolls to the pilot section instead of opening a broken link.
// TODO: fill in a real contact. Do not invent one.
export const PILOT_CONTACT: string = '';

export const pilotHref = PILOT_CONTACT.trim() ? PILOT_CONTACT.trim() : '#pilot';
