/** Screens captured from the running app (seed data, made-up people), shown in a plain phone frame. */

function IPhone({ src, alt, bar = 'var(--shot-paper)', label }: { src: string; alt: string; bar?: string; label?: string }) {
  return (
    <figure className="iphone">
      <div className="iphone-body">
        <div className="iphone-screen" style={{ background: bar }}>
          <span className="iphone-island" aria-hidden="true" />
          <img src={`${import.meta.env.BASE_URL}screens/${src}.jpg`} alt={alt} loading="lazy" decoding="async" width={450} height={974} />
        </div>
      </div>
      {label && <figcaption>{label}</figcaption>}
    </figure>
  );
}

type P = { active: boolean };

export function MosqueShot(_: P) {
  return <IPhone src="mosque-lesson" alt="The teacher’s lesson screen: the printed page of At-Tariq with two words boxed as mistakes and a Finish button." />;
}
export function PupilHomeShot(_: P) {
  return <IPhone src="pupil-home" alt="Ahmed’s home screen: At-Tariq, ayahs 1 to 17, a Read button, two words to go over and his next lesson." />;
}
export function CallShot(_: P) {
  return (
    <div className="iphone-pair">
      <IPhone src="call-teacher" label="Ustadha Amina" alt="The teacher’s screen during a call, with a word she has just marked." />
      <IPhone src="call-pupil" label="Ahmed" alt="Ahmed’s screen during the same call, showing the same page and the same marked word." />
    </div>
  );
}
export function UpdateShot(_: P) {
  return <IPhone src="parent-update" alt="The teacher reviewing a drafted update for Ahmed’s parent, with an Approve button." />;
}
export function RecordShot(_: P) {
  return <IPhone src="record" alt="Ahmed’s learning record: today’s task, last lesson, a word repeated in three lessons and recurring mistakes." />;
}
