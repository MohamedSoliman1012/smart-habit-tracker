#!/usr/bin/env node
/**
 * Seed the demo accounts used on the sign-in screen.
 *
 * It creates real Firebase Authentication accounts with the Identity Toolkit
 * REST API, then writes each demo user's profile and habits to Cloud Firestore
 * with that user's own ID token. So the data goes through the app's security
 * rules exactly as the app would write it, and the rules prove that one demo
 * account cannot touch another user's data.
 *
 * Usage:  node scripts/seed_demo.js
 * Needs only Node 18+ (global fetch). No service account key, no admin SDK.
 */
const fs = require('fs');
const path = require('path');

const API_KEY = 'AIzaSyD5D5cyPn1QwEFS4RRWbKjr9z2qyN6KW40'; // public web config
const PROJECT = 'mohamed-s-portfolio-5d3fa';
const AUTH = 'https://identitytoolkit.googleapis.com/v1/accounts:';
const FS = `https://firestore.googleapis.com/v1/projects/${PROJECT}/databases/(default)/documents`;

const day = (offset) => {
  const d = new Date();
  d.setDate(d.getDate() - offset);
  return d.toISOString().slice(0, 10);
};

const logsFrom = (days) => Object.fromEntries(days.map((d) => [day(d), true]));

const s = (v) => ({ stringValue: v });
const n = (v) => ({ doubleValue: v });
const i = (v) => ({ integerValue: String(v) });
const b = (v) => ({ booleanValue: v });
const arr = (values) => ({ arrayValue: { values } });
const map = (obj) => ({
  mapValue: { fields: Object.fromEntries(Object.entries(obj).map(([k, v]) => [k, b(v)])) },
});
const ts = (date) => ({ timestampValue: new Date(date).toISOString() });

const DEMOS = [
  {
    email: 'demo@habittracker.app',
    password: 'demo1234',
    avatar: 'avatar_demo1.png',
    profile: {
      firstName: 'Youssef',
      lastName: 'Hassan',
      contact: '01001234567',
      weightKg: 72,
      heightCm: 178,
      activityLevel: 'Moderate',
      stepGoal: 8000,
      categories: ['Religion', 'Health', 'Sports', 'Study'],
    },
    habits: [
      { id: 'pray-on-time', title: 'Pray on time', category: 'Religion', frequency: 'Daily', days: [0,1,2,3,4,5,6,7,8,9,10,11] },
      { id: 'read-quran', title: 'Read Quran', category: 'Religion', frequency: 'Daily', days: [0,1,2,3,4,5,6,7] },
      { id: 'water', title: 'Drink 2L of water', category: 'Health', frequency: 'Daily', days: [0,1,2,3,4,5] },
      { id: 'walk', title: 'Walk 20 minutes', category: 'Sports', frequency: 'Daily', days: [0,1,2,3,5,6,8] },
      { id: 'study', title: 'Study 1 hour', category: 'Study', frequency: 'Daily', days: [0,2,3,4] },
    ],
  },
  {
    email: 'demo2@habittracker.app',
    password: 'demo1234',
    avatar: 'avatar_demo2.png',
    profile: {
      firstName: 'Nour',
      lastName: 'Adel',
      contact: '01109876543',
      weightKg: 60,
      heightCm: 165,
      activityLevel: 'High',
      stepGoal: 10000,
      categories: ['Study', 'Health', 'Sports', 'Food'],
    },
    habits: [
      { id: 'read-10', title: 'Read 10 pages', category: 'Study', frequency: 'Daily', days: [0,1,2,3,4,5,6,7,8,9] },
      { id: 'stretch', title: 'Stretch', category: 'Sports', frequency: 'Daily', days: [0,1,2,4,5] },
      { id: 'no-sugar', title: 'No sugary drinks', category: 'Food', frequency: 'Daily', days: [0,1,3] },
      { id: 'sleep', title: 'Sleep before 11 PM', category: 'Health', frequency: 'Daily', days: [0,2,3,4,5,6] },
      { id: 'call-family', title: 'Call family', category: 'Relationships', frequency: 'Weekly', days: [1] },
    ],
  },
];

async function signUpOrSignIn(email, password) {
  const post = async (endpoint, body) => {
    const res = await fetch(`${AUTH}${endpoint}?key=${API_KEY}`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(body),
    });
    return { ok: res.ok, json: await res.json() };
  };
  let out = await post('signUp', { email, password, returnSecureToken: true });
  if (!out.ok && out.json.error && out.json.error.message === 'EMAIL_EXISTS') {
    out = await post('signInWithPassword', { email, password, returnSecureToken: true });
  }
  if (!out.ok) throw new Error(`auth failed for ${email}: ${JSON.stringify(out.json)}`);
  return { idToken: out.json.idToken, uid: out.json.localId };
}

async function writeDoc(token, url, fields) {
  const res = await fetch(url, {
    method: 'PATCH',
    headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({ fields }),
  });
  if (!res.ok) {
    throw new Error(`${url} -> ${res.status} ${await res.text()}`);
  }
}

(async () => {
  for (const demo of DEMOS) {
    const { idToken, uid } = await signUpOrSignIn(demo.email, demo.password);
    const avatarPath = path.join(__dirname, '..', 'assets', 'demo', demo.avatar);
    const photo = fs.readFileSync(avatarPath).toString('base64');
    const p = demo.profile;

    await writeDoc(idToken, `${FS}/users/${uid}`, {
      firstName: s(p.firstName),
      lastName: s(p.lastName),
      contact: s(p.contact),
      email: s(demo.email),
      weightKg: n(p.weightKg),
      heightCm: n(p.heightCm),
      activityLevel: s(p.activityLevel),
      stepGoal: i(p.stepGoal),
      categories: arr(p.categories.map(s)),
      photo: s(photo),
    });

    for (const habit of demo.habits) {
      const logs = logsFrom(habit.days);
      await writeDoc(idToken, `${FS}/users/${uid}/habits/${habit.id}`, {
        title: s(habit.title),
        description: s(''),
        category: s(habit.category),
        frequency: s(habit.frequency),
        doneOn: habit.days.includes(0) ? s(day(0)) : { nullValue: null },
        logs: map(logs),
        createdAt: ts(Date.now() - habit.days.length * 86400000),
        updatedAt: ts(Date.now()),
      });
    }
    console.log(`seeded ${demo.email} (uid ${uid}) with ${demo.habits.length} habits`);
  }
  console.log('\nDemo credentials:');
  for (const d of DEMOS) console.log(`  ${d.email}  /  ${d.password}`);
})().catch((e) => {
  console.error(e.message);
  process.exit(1);
});
