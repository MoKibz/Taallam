/** Screens captured from the running app (seed data, made-up people), shown in a plain phone frame. */

export const SHOTS = {
  mosque: { src: 'mosque-lesson', alt: 'The teacher’s lesson screen: the printed page of At-Tariq with two words boxed as mistakes and a Finish button.' },
  home: { src: 'pupil-home', alt: 'Ahmed’s home screen: At-Tariq, ayahs 1 to 17, a Read button, two words to go over and his next lesson.' },
  callTeacher: { src: 'call-teacher', alt: 'The teacher’s screen during a call, with a word she has just marked.' },
  callPupil: { src: 'call-pupil', alt: 'Ahmed’s screen during the same call, showing the same page and the same marked word.' },
  update: { src: 'parent-update', alt: 'The teacher checking an update she wrote for Ahmed’s parent, with an Approve button.' },
  record: { src: 'record', alt: 'Ahmed’s learning record: today’s task, last lesson, a word repeated in three lessons and recurring mistakes.' },
} as const;
export type ShotKey = keyof typeof SHOTS;

export function IPhone({ shot, label, decorative }: { shot: ShotKey; label?: string; decorative?: boolean }) {
  const s = SHOTS[shot];
  return (
    <figure className="iphone">
      <div className="iphone-body">
        <div className="iphone-screen">
          <span className="iphone-island" aria-hidden="true" />
          <img src={`${import.meta.env.BASE_URL}screens/${s.src}.jpg`} alt={decorative ? '' : s.alt} decoding="async" width={450} height={974} />
        </div>
      </div>
      {label && <figcaption>{label}</figcaption>}
    </figure>
  );
}

/** What one chapter shows: a single phone, or the teacher and pupil side by side. */
export function Shot({ shots }: { shots: readonly ShotKey[] }) {
  if (shots.length === 1) return <IPhone shot={shots[0]} />;
  return (
    <div className="iphone-pair">
      <IPhone shot={shots[0]} label="Ustadha Amina" />
      <IPhone shot={shots[1]} label="Ahmed" />
    </div>
  );
}
