import { Reveal } from './bits';

type Plan = { name: string; price: string; teachers: string; pupils: string; hours: string };

// Proposed prices from the team's revised UK market research, 28 November 2026.
// They have not been tested with a paying school. Do not change a figure here without the research.
const TEACHER: Plan[] = [
  { name: 'Free', price: 'Free', teachers: '1', pupils: '5', hours: '7.5' },
  { name: 'Go', price: 'US$4.99', teachers: '1', pupils: '10', hours: '28' },
  { name: 'Individual Pro', price: 'US$14.99', teachers: '1', pupils: '30', hours: '90' },
];
const SCHOOL: Plan[] = [
  { name: 'Madrasa Starter', price: '£69', teachers: '5', pupils: '150', hours: '375' },
  { name: 'Madrasa Pro', price: '£179', teachers: '15', pupils: '450', hours: '1,125' },
  { name: 'Enterprise', price: 'from £349', teachers: '30', pupils: '900', hours: '2,250' },
];

const SOURCES = [
  ['Madrassah Next track brief', 'https://mosqueexpo.com/hackathon/madrassah-next/'],
  ['Hackathon judging rubric', 'https://mosqueexpo.com/hackathon/submit/'],
  ['Census 2021, religion in England and Wales (ONS)', 'https://www.ons.gov.uk/peoplepopulationandcommunity/culturalidentity/religion/bulletins/religionenglandandwales/census2021'],
  ['IBEAMS published prices', 'https://www.ibeuk.org/pricing/'],
  ['IlmFlow published prices', 'https://ilmflow.co.uk/#pricing'],
  ['A UK madrasa’s published fees (Luton Central Mosque)', 'https://lutoncentralmosque.org/services/madrassa/'],
  ['Out-of-school settings code of practice (DfE)', 'https://www.gov.uk/government/publications/keeping-children-safe-in-out-of-school-settings-code-of-practice'],
  ['Children’s Code (ICO)', 'https://ico.org.uk/for-organisations/uk-gdpr-guidance-and-resources/childrens-information/childrens-code-guidance-and-resources/age-appropriate-design-a-code-of-practice-for-online-services/'],
] as const;

function Plans({ title, plans, base }: { title: string; plans: Plan[]; base?: boolean }) {
  return (
    <div className="plan-group">
      <h3>{title}</h3>
      <ul className="plans">
        {plans.map((p) => (
          <li key={p.name} className="plan">
            <p className="plan-name">{p.name}</p>
            <p className="plan-price">
              {p.price}
              {p.price !== 'Free' && <span> a month</span>}
            </p>
            <dl>
              <div><dt>{p.teachers === '1' ? 'Teacher' : 'Teachers'}</dt><dd>{p.teachers}</dd></div>
              <div><dt>Pupils</dt><dd>{p.pupils}</dd></div>
              <div><dt>Live hours a month</dt><dd>{p.hours}</dd></div>
            </dl>
            {base && p.name === 'Enterprise' && <p className="plan-note">Allowances at the starting price.</p>}
          </li>
        ))}
      </ul>
    </div>
  );
}

export function Pricing() {
  return (
    <section className="section" id="pricing" aria-labelledby="pricing-title">
      <Reveal as="h2"><span id="pricing-title">Proposed prices</span></Reveal>
      <Reveal>
        <p className="pricing-lede">
          These are the prices we plan to test with schools. No school has paid them yet.
        </p>
      </Reveal>
      <Reveal><Plans title="For one teacher" plans={TEACHER} /></Reveal>
      <Reveal><Plans title="For a madrasa" plans={SCHOOL} base /></Reveal>
      <p className="footnote">
        A madrasa shares its pupils and live hours across all its teachers. Live hours are for online lessons. The register,
        homework and reading at the mosque use none.
      </p>

      <div className="facts">
        <div>
          <h3>Pilot pricing</h3>
          <p>
            The pilot is there to test these prices. At the end of four weeks we ask the committee whether it would carry on
            at the price for its plan.
          </p>
        </div>
        <div>
          <h3>Family access</h3>
          <p>
            A guardian joins by invitation from the school. The plans count teachers, pupils and live hours, not guardians,
            and a parent listening to a lesson uses no extra hours.
          </p>
        </div>
        <div>
          <h3>Updates for guardians</h3>
          <p>
            The teacher writes each update and approves it before it is sent. Nothing is written or sent automatically.
          </p>
        </div>
      </div>

      <div className="evidence">
        <h3>What this rests on</h3>
        <p>
          Four exploratory conversations at the hackathon: an online Quran academy contact, a convert support adviser, a
          school teacher who is also a madrasa parent, and an exhibitor. These were conversations, not pilots. No school is
          paying, and nothing has been signed.
        </p>
        <ul>
          {SOURCES.map(([label, url]) => (
            <li key={url}><a href={url} target="_blank" rel="noopener">{label}</a></li>
          ))}
        </ul>
      </div>
    </section>
  );
}
