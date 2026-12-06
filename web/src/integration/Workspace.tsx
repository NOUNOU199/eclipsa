import { Temporal } from "@js-temporal/polyfill";
import { ArrowLeft, ArrowUpRight, LocateFixed, MapPin, Pause, Square } from "lucide-react";
import Disclosure from "../components/Disclosure";
import ObservingSession from "../observation/ObservingSession";
import { createEmptyRequest, makeTarget } from "../observation/defaults";
import {
  fromGear,
  type Gear as FieldGear,
} from "../services/equipmentProfileService";
import { useEffect, useRef, useState } from "react";
import { Link, useNavigate, useParams } from "react-router-dom";
import { AuthShell } from "../pages/AuthPage";
import { authService, takeAuthReturn } from "../auth/authService";
import { api, ApiError, currentSession, query } from "../services/api";
import type { Session } from "../services/api";
import { EquipmentProfiles } from "./EquipmentProfiles";
import {
  ActivityCard,
  formData,
  instant,
  message,
  pathId,
  Result,
  Shell,
  useLoad,
} from "./ui";
import type {
  Activity,
  ActivityPage,
  Card,
  Named,
  Option,
  Site,
  Slot,
  Trip,
} from "./ui";

export function AuthCallback() {
  const attempted = useRef(false);
  const navigate = useNavigate();
  const [recovery, setRecovery] = useState<Session | null>(null);
  const [error, setError] = useState("");
  const [pending, setPending] = useState(false);
  useEffect(() => {
    if (attempted.current) return;
    attempted.current = true;
    void authService.callback().then(
      (session) =>
        session
          ? setRecovery(session)
          : navigate(takeAuthReturn(), { replace: true }),
      (e) => setError(message(e)),
    );
  }, [navigate]);
  return (
    <AuthShell>
      <section className="auth-form">
        <h1 className="auth-heading">{recovery ? "Choose a new password" : error ? "Could not use this link" : "Confirming your sign-in"}</h1>
        {error && <p className="auth-alert" role="alert">{error}</p>}
        {!recovery && !error && <p role="status">Checking your link…</p>}
        {recovery && (
          <form onSubmit={event => {
            event.preventDefault();
            const d = formData(event);
            setError("");
            setPending(true);
            void authService.updatePassword(d.password, recovery.access_token)
              .then(() => navigate("/signin", { replace: true, state: { passwordUpdated: true } }), cause => setError(message(cause)))
              .finally(() => setPending(false));
          }}>
            <label className="auth-field">
              New password
              <input className="auth-input" name="password" type="password" autoComplete="new-password" required minLength={8} />
            </label>
            <button className="auth-submit" disabled={pending}>{pending ? "Updating password…" : "Update password"}</button>
          </form>
        )}
        {error && <Link className="auth-link auth-recovery-back" to="/forgot-password">Request a new link <ArrowUpRight size={15} aria-hidden="true" /></Link>}
        <Link className="auth-link auth-recovery-back" to="/signin"><ArrowLeft size={15} aria-hidden="true" /> Back to sign in</Link>
      </section>
    </AuthShell>
  );
}

export function Recover() {
  const [notice, setNotice] = useState("");
  const [error, setError] = useState("");
  const [pending, setPending] = useState(false);
  return (
    <AuthShell>
      <form className="auth-form" onSubmit={event => {
        event.preventDefault();
        const { email } = formData(event);
        setPending(true);
        setError("");
        setNotice("");
        void authService.recover(email)
          .then(() => setNotice("Check your inbox for a password reset link. If you don’t receive it, check the address and try again."), cause => setError(message(cause)))
          .finally(() => setPending(false));
      }}>
        <h1 className="auth-heading">Reset password</h1>
        {error && <p className="auth-alert" role="alert">{error}</p>}
        {notice && <p className="auth-alert" role="status">{notice}</p>}
        <label className="auth-field">
          Email
          <input className="auth-input" name="email" type="email" autoComplete="email" required />
        </label>
        <button className="auth-submit" disabled={pending}>{pending ? "Sending link…" : notice ? "Send another link" : "Send recovery email"}</button>
        <Link className="auth-link auth-recovery-back" to="/signin"><ArrowLeft size={15} aria-hidden="true" /> Back to sign in</Link>
      </form>
    </AuthShell>
  );
}

export function useAction() {
  const [error, setError] = useState("");
  const [pending, setPending] = useState(false);
  const locked = useRef(false);
  async function act(work: () => Promise<void>) {
    if (locked.current) return;
    locked.current = true;
    setError("");
    setPending(true);
    try {
      await work();
    } catch (e) {
      setError(message(e));
    } finally {
      locked.current = false;
      setPending(false);
    }
  }
  return { error, pending, act };
}

type Event = {
  kind: string;
  clientEventId: string;
  occurredAt: string;
  planTargetId?: string;
  note?: string;
  sector?: {
    azimuthFromDeg: number;
    azimuthToDeg: number;
    minimumClearAltitudeDeg: number;
  };
};
type Summary = {
  gear: { configuration: FieldGear };
  trip: Trip;
  accepted: Option;
  original: Option;
  targets: Array<{ id: string; targetId: string }>;
  catalogue: Named[];
  events: Event[];
};
type Revision = { version: number; reason: string; schedule: Option };
type Live = {
  trip: Trip;
  accepted: Option;
  now: Slot | null;
  next: Slot | null;
  pointing: { altitudeDeg: number; azimuthDeg: number } | null;
  usableMinutes: number;
  weather: { status: string; source: string; measurements?: { cloudCoverPct: number | null } | null } | null;
  at?: string;
  weatherAgeSeconds: number | null;
  warnings: string[];
  equipmentActions: string[];
  pending: Revision | null;
};
type Preview = { previewId: string; audience: string; card: Card };

const tripActionLabels: Record<string, string> = {
  arrive: "Mark arrival",
  cancel: "Cancel trip",
  complete: "Mark observed",
  depart: "Start travel",
  finish: "Finish trip",
  interruptExposure: "Interrupt exposure",
  note: "Field note",
  pause: "Pause observing",
  reachParking: "Reached parking",
  ready: "Ready to observe",
  reportObstruction: "Reported obstruction",
  resume: "Resume observing",
  skip: "Skip target",
  startExposure: "Start exposure",
};

const phaseLabels: Record<string, string> = {
  saved: "Ready to depart", traveling: "On the way", walking: "Walking to the site",
  arrived: "Setting up", observing: "Observing", paused: "On a break",
  finished: "Trip completed", cancelled: "Trip cancelled",
};

export function TripPage() {
  const { tripId } = useParams();
  return tripId ? <TripWorkspace key={tripId} tripId={tripId} /> : null;
}

function TripWorkspace({ tripId }: { tripId: string }) {
  const section = "/trips/" + pathId(tripId);
  const [revision, setRevision] = useState(0);
  const [updated, setUpdated] = useState<Trip>();
  const [preview, setPreview] = useState<Preview>();
  const [published, setPublished] = useState<Activity | null>();
  const [target, setTarget] = useState("");
  const [queued, setQueued] = useState<Event | null>(null);
  const [notice, setNotice] = useState("");
  const { error, pending, act } = useAction();
  const data = useLoad(
    () => api<Summary>(section + "/summary"),
    [section, revision],
  );
  const live = useLoad(() => api<Live>(section + "/live"), [section, revision]);
  const trip = [updated, live.value?.trip, data.value?.trip].find(candidate => candidate?.id === tripId);
  const queueKey = `astrogaze.trip-event.${currentSession()?.user.id}.${tripId}`;
  useEffect(() => {
    try {
      setQueued(JSON.parse(localStorage.getItem(queueKey) ?? "null"));
    } catch {
      setQueued(null);
    }
    setPreview(undefined);
    setPublished(undefined);
    setTarget("");
  }, [queueKey]);
  useEffect(() => {
    const refresh = () => {
      setUpdated(undefined);
      setRevision((x) => x + 1);
    };
    const timer = window.setInterval(() => {
      if (document.visibilityState === "visible") refresh();
    }, 30000);
    window.addEventListener("focus", refresh);
    return () => {
      window.clearInterval(timer);
      window.removeEventListener("focus", refresh);
    };
  }, []);
  const session = trip?.session ? "/me/sessions/" + trip.session.id : null;
  async function sync(event: Event) {
    localStorage.setItem(queueKey, JSON.stringify(event));
    setQueued(event);
    try {
      const next = await api<Trip>(section + "/events", {
        method: "POST",
        body: event,
      });
      setUpdated(next);
      localStorage.removeItem(queueKey);
      setQueued(null);
      setRevision((x) => x + 1);
    } catch (e) {
      if (e instanceof ApiError && [404, 409, 422].includes(e.status))
        setRevision((x) => x + 1);
      throw e;
    }
  }
  function eventTime(time?: string) {
    if (!time || !trip) return new Date().toISOString();
    try {
      return Temporal.PlainDateTime.from(time)
        .toZonedDateTime(trip.timeZone, { disambiguation: "reject" })
        .toInstant().toString();
    } catch {
      throw new Error("Choose an unambiguous date and time in the observing site's time zone.");
    }
  }
  async function send(kind: string, extra: Partial<Event> = {}, localTime?: string) {
    await sync({
      kind,
      clientEventId: crypto.randomUUID(),
      occurredAt: eventTime(localTime),
      ...extra,
    });
  }
  const names = new Map(data.value?.catalogue.map((t) => [t.id, t.name]));
  const name = (targetId: string | null | undefined) =>
    names.get(
      data.value?.targets.find((t) => t.id === targetId)?.targetId ?? "",
    ) ?? "";
  const actions: Record<string, string[]> = {
    saved: ["depart", "arrive", "cancel"],
    traveling: ["reachParking", "arrive", "cancel"],
    walking: ["arrive", "cancel"],
    arrived: ["ready", "cancel"],
    observing: ["pause", "finish", "cancel"],
    paused: ["resume", "finish", "cancel"],
  };
  const summary = data.value;
  const accepted = live.value?.accepted ?? summary?.accepted;
  const field = createEmptyRequest();
  if (trip && summary && accepted) {
    field.equipment = fromGear(summary.gear.configuration);
    field.targets = summary.targets.map((t) => ({
      ...makeTarget({
        name: name(t.id),
        category: "other",
        apiTargetId: t.targetId,
      }),
      id: t.id,
    }));
    field.start = {
      label: accepted.site.name,
      lat: accepted.site.lat,
      lng: accepted.site.lon,
      timeZone: trip.timeZone,
      source: "map",
    };
    field.searchMode = "fixed_site";
    field.fixedSite = field.start;
  }
  const blocks = (accepted?.slots ?? []).map((slot) => {
    const target =
      slot.kind === "observe"
        ? field.targets.find((t) => t.id === slot.planTargetId)
        : undefined;
    return {
      id: target?.id ?? slot.kind + "-" + slot.startsAt,
      label: target?.name ?? slot.kind,
      start: Date.parse(slot.startsAt),
      end: Date.parse(slot.endsAt),
      target,
    };
  });
  return (
    <Shell title="Observing trip">
      <Result error={error || data.error || live.error} waiting={!trip} />
      {trip && (
        <>
          {live.value?.warnings.includes("demoScheduleNotValidated") && (
            <aside role="note">
              <strong>Demo live session</strong>
              <p>
                This illustrative schedule is for the jury walkthrough. The
                backend did not validate site access, travel, weather, or target
                visibility for these times.
              </p>
            </aside>
          )}
          <div className="int-trip-meta">
            <p>{phaseLabels[trip.phase] ?? trip.phase}{accepted ? ` · ${accepted.site.name}` : ""}</p>
            <Link className="int-link" to={`/plan/${trip.planId}/compare?run=${trip.comparisonId}`}>
              Open original comparison <ArrowUpRight size={15} aria-hidden="true" />
            </Link>
          </div>
          {!trip.finishedAt && trip.phase !== "observing" && (actions[trip.phase] ?? []).filter(kind => kind !== "cancel").map((kind, index) => (
            <button key={kind} className={index === 0 ? "int-primary" : undefined} disabled={pending || !!queued} onClick={() => void act(() => send(kind))}>
              {tripActionLabels[kind]}
            </button>
          ))}
          {queued && (
            <article>
              <p>
                One event needs confirmation. Retry sends the same event ID and
                time.
              </p>
              <button
                disabled={pending}
                onClick={() => void act(() => sync(queued))}
              >
                Retry pending event
              </button>
              <button
                disabled={pending}
                onClick={() => {
                  if (
                    confirm(
                      "Discard the local pending event? Check the history first.",
                    )
                  ) {
                    localStorage.removeItem(queueKey);
                    setQueued(null);
                    setRevision((x) => x + 1);
                  }
                }}
              >
                Discard queued event
              </button>
            </article>
          )}
          {trip.session && accepted && summary && (
            <section className="obs-results__body obs-session">
              <ObservingSession
                request={field}
                session={{
                  arrivedAt: trip.session.startedAt,
                  observedTargetIds: trip.completed,
                }}
                activeSince={trip.session.activeSince}
                recordedSeconds={trip.session.recordedActiveSeconds}
                blocks={blocks}
                equipmentActions={live.value?.equipmentActions ?? []}
                liveTarget={live.value && !trip.finishedAt ? {
                  current: live.value.now?.planTargetId ?? null,
                  next: live.value.next?.planTargetId ?? null,
                  pointing: live.value.pointing,
                } : undefined}
                saving={pending || !!queued || trip.phase !== "observing"}
                onToggle={(id) =>
                  void act(() => send("complete", { planTargetId: id }))
                }
              />
            </section>
          )}
          {live.value && !trip.finishedAt && (
            <article>
              <h2>Planned-site conditions</h2>
              <p>{live.value.weather?.status === "available"
                ? <>{live.value.weather.source}{live.value.weather.measurements?.cloudCoverPct != null ? ` · ${live.value.weather.measurements?.cloudCoverPct}% cloud cover` : ""}{live.value.weatherAgeSeconds != null ? ` · ${Math.max(0, Math.round(live.value.weatherAgeSeconds / 60))} min old` : ""}</>
                : "Forecast unavailable for this site."}</p>
              {live.value.at && <p>Session last checked {instant(live.value.at, trip.timeZone)}</p>}
              <button onClick={() => setRevision((value) => value + 1)}>Refresh conditions</button>
            </article>
          )}
          {!trip.finishedAt && (
            <article className="int-session-controls">
              <div className="int-session-controls__head">
                <h2>Session controls</h2>
                {trip.phase === "observing" && (
                  <div className="int-action-row">
                    <button type="button" disabled={pending || !!queued || !!trip.exposure} onClick={() => void act(() => send("pause"))}>
                      <Pause size={14} aria-hidden="true" /> Pause observing
                    </button>
                    <button type="button" disabled={pending || !!queued || !!trip.exposure} onClick={() => void act(() => send("finish"))}>
                      <Square size={13} aria-hidden="true" /> Finish trip
                    </button>
                  </div>
                )}
              </div>
              {trip.exposure && <p className="int-help">Complete or interrupt the running exposure before pausing or finishing.</p>}
              <Disclosure label="Advanced trip actions" className="int-session-tools">
                {trip.phase === "observing" && (
                  <section className="int-tool" aria-labelledby="target-tools">
                    <h3 id="target-tools">Target actions</h3>
                    <label>
                      Target
                      <select value={target} onChange={event => setTarget(event.target.value)}>
                        <option value="" disabled>Select a target</option>
                        {data.value?.targets.map(item => <option key={item.id} value={item.id}>{name(item.id)}</option>)}
                      </select>
                    </label>
                    <div className="int-action-row">
                      {["complete", "skip", "startExposure", "interruptExposure"].map(kind => (
                        <button key={kind} type="button"
                          disabled={!target || pending || !!queued || (
                            kind === "interruptExposure" ? trip.exposure?.planTargetId !== target
                              : kind === "startExposure" || kind === "skip" ? !!trip.exposure
                              : !!trip.exposure && trip.exposure.planTargetId !== target
                          )}
                          onClick={() => void act(() => send(kind, { planTargetId: target }))}>
                          {tripActionLabels[kind]}
                        </button>
                      ))}
                    </div>
                  </section>
                )}
                {(trip.phase === "observing" || trip.phase === "paused") && (
                  <>
                    <form className="int-tool" onSubmit={event => {
                      event.preventDefault();
                      const form = event.currentTarget;
                      const { note } = formData(event);
                      void act(async () => {
                        await send("note", { note });
                        form.reset();
                        setNotice("Field note recorded.");
                      });
                    }}>
                      <h3>Field note</h3>
                      <label>What did you notice?
                        <textarea name="note" rows={3} required maxLength={2000} />
                      </label>
                      <button disabled={pending || !!queued}>Add note</button>
                    </form>
                    <form className="int-tool" onSubmit={event => {
                      event.preventDefault();
                      const d = formData(event);
                      void act(() => send("reportObstruction", { sector: {
                        azimuthFromDeg: Number(d.from),
                        azimuthToDeg: Number(d.to),
                        minimumClearAltitudeDeg: Number(d.alt),
                      } }));
                    }}>
                      <h3>Horizon obstruction</h3>
                      <p className="int-help">Use compass bearings. North is 0° and east is 90°.</p>
                      <div className="int-field-grid">
                        <label>From bearing (°)<input type="number" min="0" max="360" step="any" name="from" required /></label>
                        <label>To bearing (°)<input type="number" min="0" max="360" step="any" name="to" required /></label>
                        <label>Clear altitude (°)<input type="number" min="0" max="90" step="any" name="alt" required /></label>
                      </div>
                      <button disabled={pending || !!queued}>Report obstruction</button>
                    </form>
                    <form className="int-tool" onSubmit={event => {
                      event.preventDefault();
                      const form = event.currentTarget;
                      const { reason } = formData(event);
                      void act(async () => {
                        await api(section + "/revisions", {
                          method: "POST",
                          body: { expectedScheduleVersion: trip.scheduleVersion, fromAt: eventTime(), reason },
                        });
                        form.reset();
                        setNotice("Schedule revision requested.");
                        setRevision(value => value + 1);
                      });
                    }}>
                      <h3>Update the schedule</h3>
                      <p className="int-help">Your accepted schedule stays active while you review the proposal.</p>
                      <label>Reason for the change<input name="reason" maxLength={200} required /></label>
                      <button disabled={pending || !!queued}>Propose revision</button>
                    </form>
                  </>
                )}
                <form className="int-tool" onSubmit={event => {
                  event.preventDefault();
                  const { kind, occurredAt } = formData(event);
                  void act(() => send(kind, {}, occurredAt));
                }}>
                  <h3>Log a past action</h3>
                  <p className="int-help">Use the observing site's local time, {trip.timeZone}.</p>
                  <div className="int-field-grid int-field-grid--time">
                    <label>Action
                      <select name="kind" required defaultValue="">
                        <option value="" disabled>Select an action</option>
                        {(actions[trip.phase] ?? []).filter(kind => kind !== "cancel").map(kind => <option key={kind} value={kind}>{tripActionLabels[kind]}</option>)}
                      </select>
                    </label>
                    <label>Local date and time<input type="datetime-local" name="occurredAt" required /></label>
                  </div>
                  <button disabled={pending || !!queued || !!trip.exposure}>Log action</button>
                </form>
                <div className="int-tool">
                  <button type="button" disabled={pending || !!queued || !!trip.exposure} onClick={() => {
                    if (window.confirm("Cancel this trip?")) void act(() => send("cancel"));
                  }}>Cancel trip</button>
                </div>
              </Disclosure>
            </article>
          )}
          {live.value?.pending && (
            <article>
              <h2>Proposed revision {live.value.pending.version}</h2>
              <p>{live.value.pending.reason}</p>
              <ol>
                {live.value.pending.schedule.slots.map((s) => (
                  <li key={s.kind + s.startsAt}>
                    {s.kind} {name(s.planTargetId)} ·{" "}
                    {instant(s.startsAt, trip.timeZone)}
                  </li>
                ))}
              </ol>
              {["accept", "decline"].map((decision) => (
                <button
                  key={decision}
                  disabled={pending || !!queued}
                  onClick={() =>
                    void act(async () => {
                      await api(
                        `${section}/revisions/${live.value!.pending!.version}/decision`,
                        {
                          method: "POST",
                          body: {
                            expectedScheduleVersion: trip.scheduleVersion,
                            decision,
                          },
                        },
                      );
                      setUpdated(undefined);
                      setRevision((x) => x + 1);
                    })
                  }
                >
                  {decision} revision
                </button>
              ))}
            </article>
          )}
          <article>
            <Disclosure label="Recorded events">
            <ul>
              {data.value?.events.map((e) => (
                <li key={e.clientEventId}>
                  {tripActionLabels[e.kind] ?? e.kind} · {instant(e.occurredAt, trip.timeZone)} {e.note}
                </li>
              ))}
            </ul>
            </Disclosure>
          </article>
          {session && trip.phase === "finished" && (
            <article>
              <h2>Share session</h2>
              <button
                disabled={pending}
                onClick={() =>
                  void act(async () => {
                    const [p, a] = await Promise.all([
                      api<Preview>(session + "/share-preview"),
                      api<Activity | null>(session + "/publication"),
                    ]);
                    setPreview(p);
                    setPublished(a);
                  })
                }
              >
                Load share preview
              </button>
              {preview && (
                <>
                  <ActivityCard card={preview.card} />
                  <p>Audience · Signed-in observers</p>
                  <p>Publication · {published ? "Published" : "Private"}</p>
                  <form
                    className="int-row"
                    onSubmit={(e) => {
                      e.preventDefault();
                      const d = formData(e);
                      void act(async () =>
                        setPreview(
                          await api<Preview>(session + "/share-preview", {
                            method: "POST",
                            body: {
                              title: d.title,
                              caption: d.caption || null,
                              includeGear: d.gear === "on",
                            },
                          }),
                        ),
                      );
                    }}
                  >
                    <label>
                      Card title
                      <input
                        name="title"
                        defaultValue={preview.card.title}
                        required
                        maxLength={120}
                      />
                    </label>
                    <label>
                      Caption
                      <input name="caption" maxLength={500} />
                    </label>
                    <label>
                      <input name="gear" type="checkbox" /> Include gear
                    </label>
                    <button disabled={pending}>Update preview</button>
                  </form>
                  <form
                    onSubmit={(e) => {
                      e.preventDefault();
                      void act(async () => {
                        setPublished(
                          await api<Activity>(session + "/publication", {
                            method: "PUT",
                            body: {
                              previewId: preview.previewId,
                              confirmed: true,
                            },
                          }),
                        );
                        setNotice("Session published.");
                      });
                    }}
                  >
                    <label>
                      <input type="checkbox" required key={preview.previewId} />{" "}
                      I reviewed this card and want to share it
                    </label>
                    <button disabled={pending}>Publish reviewed card</button>
                  </form>
                  {published && (
                    <button
                      disabled={pending}
                      onClick={() =>
                        void act(async () => {
                          await api(session + "/publication", {
                            method: "DELETE",
                          });
                          setPublished(null);
                          setPreview(undefined);
                          setNotice("Publication revoked.");
                        })
                      }
                    >
                      Revoke publication
                    </button>
                  )}
                </>
              )}
              {notice && <p role="status">{notice}</p>}
            </article>
          )}
        </>
      )}
    </Shell>
  );
}

type ProfileData = {
  handle: string | null;
  displayName: string | null;
  bio: string | null;
  discoverable: boolean;
  avatarUrl: string | null;
};
export function Profile() {
  const p = useLoad(() => api<ProfileData>("/me/profile"), []);
  const { act, error, pending } = useAction();
  const [notice, setNotice] = useState("");
  return (
    <Shell title="Edit profile" actions={<Link className="int-link" to="/profile"><ArrowLeft size={15} aria-hidden="true" /> Back to profile</Link>}>
      <Result error={error || p.error} waiting={!p.value} />
      {p.value && (
        <form
          onSubmit={(e) => {
            e.preventDefault();
            const d = formData(e);
            void act(async () => {
              p.setValue(
                await api<ProfileData>("/me/profile", {
                  method: "PATCH",
                  body: {
                    handle: d.handle || null,
                    displayName: d.name || null,
                    bio: d.bio || null,
                    avatarUrl: d.avatar || null,
                    discoverable: d.discovery === "on",
                  },
                }),
              );
              setNotice("Profile saved.");
            });
          }}
        >
          <article className="int-narrow">
            <h2>Observer details</h2>
            {p.value.avatarUrl && <img className="int-avatar" src={p.value.avatarUrl} alt="Current profile avatar" referrerPolicy="no-referrer" onError={event => { event.currentTarget.hidden = true; }} />}
            <label>
              Display name
              <input
                name="name"
                defaultValue={p.value.displayName ?? ""}
                maxLength={80}
              />
            </label>
            <label>
              Handle
              <input
                name="handle"
                defaultValue={p.value.handle ?? ""}
                pattern="[a-zA-Z0-9_]{3,32}"
              />
            </label>
            <label>
              Bio
              <textarea
                name="bio"
                defaultValue={p.value.bio ?? ""}
                maxLength={500}
              />
            </label>
            <label>
              Avatar URL (optional)
              <input
                name="avatar"
                type="url"
                defaultValue={p.value.avatarUrl ?? ""}
              />
            </label>
            <label>
              <input
                name="discovery"
                type="checkbox"
                defaultChecked={p.value.discoverable}
              />{" "}
              Allow signed-in observers to discover my profile
            </label>
            <p>Turning off discovery revokes your published sessions.</p>
            <button className="int-primary" disabled={pending}>{pending ? "Saving profile…" : "Save profile"}</button>
            {notice && <p role="status">{notice}</p>}
          </article>
        </form>
      )}
      <EquipmentProfiles />
    </Shell>
  );
}

type Observer = {
  handle: string;
  displayName: string;
  bio: string | null;
  following?: boolean;
};
export function Community() {
  const { act, error, pending } = useAction();
  const [feed, setFeed] = useState<ActivityPage>();
  const [results, setResults] = useState<Observer[]>([]);
  const [person, setPerson] = useState<Observer>();
  const [activities, setActivities] = useState<ActivityPage>();
  const [searched, setSearched] = useState(false);
  const initial = useLoad(() => api<ActivityPage>("/feed"), []);
  const currentFeed = feed ?? initial.value;
  async function open(handle: string) {
    const [observer, cards] = await Promise.all([
      api<Observer>("/observers/" + pathId(handle)),
      api<ActivityPage>("/observers/" + pathId(handle) + "/activities"),
    ]);
    setPerson(observer);
    setActivities(cards);
  }
  function cards(data: ActivityPage | undefined, author?: string) {
    if (!data) return null;
    return (
      <>
        <ul className="int-activity-list">
          {data.items.map(activity => (
            <li key={activity.id}>
              <Link className="int-link" to={`/community/activity/${pathId(activity.id)}`}>
                {activity.card.title} <ArrowUpRight size={15} aria-hidden="true" />
              </Link>
              <p>{activity.author.displayName} · {activity.card.observingDate}</p>
            </li>
          ))}
        </ul>
        {!data.items.length && <p>No published activity.</p>}
        {data.nextCursor && (
          <button
            disabled={pending}
            onClick={() =>
              void act(async () => {
                const next = await api<ActivityPage>(
                  (author
                    ? "/observers/" + pathId(author) + "/activities"
                    : "/feed") +
                    "?" +
                    query({ cursor: data.nextCursor! }),
                );
                (author ? setActivities : setFeed)({
                  ...next,
                  items: [...data.items, ...next.items],
                });
              })
            }
          >
            Load more activity
          </button>
        )}
      </>
    );
  }
  return (
    <Shell title="Discover observers" actions={<Link className="int-link" to="/community"><ArrowLeft size={15} aria-hidden="true" /> Back to community</Link>}>
      <Result error={error || initial.error} waiting={!initial.value} />
      <form
        className="int-row"
        onSubmit={(e) => {
          e.preventDefault();
          const d = formData(e);
          void act(async () => {
            setResults(await api<Observer[]>("/observers?" + query({ q: d.search.trim() })));
            setSearched(true);
          });
        }}
      >
        <label>
          Find observers
          <input name="search" type="search" placeholder="Name or handle" required />
        </label>
        <button className="int-primary" disabled={pending}>{pending ? "Searching…" : "Search observers"}</button>
      </form>
      {searched && !results.length && <p role="status">No observers found. Try another name or handle.</p>}
      {results.map(observer => (
        <article className="int-row" key={observer.handle}>
          <div><h2>{observer.displayName}</h2><p>@{observer.handle}</p></div>
          <button disabled={pending} onClick={() => void act(() => open(observer.handle))}>View observer</button>
        </article>
      ))}
      {person && (
        <article>
          <h2>{person.displayName}</h2>
          <p>
            @{person.handle} {person.bio}
          </p>
          <button
            disabled={pending}
            onClick={() =>
              void act(async () => {
                await api("/me/following/" + pathId(person.handle), {
                  method: person.following ? "DELETE" : "PUT",
                });
                await open(person.handle);
                setFeed(await api<ActivityPage>("/feed"));
              })
            }
          >
            {person.following ? "Unfollow" : "Follow"}
          </button>
          {cards(activities, person.handle)}
        </article>
      )}
      <h2>Following feed</h2>
      <button
        disabled={pending}
        onClick={() =>
          void act(async () => setFeed(await api<ActivityPage>("/feed")))
        }
      >
        Refresh feed
      </button>
      {cards(currentFeed)}
    </Shell>
  );
}

export function SharedActivity() {
  const { activityId } = useParams();
  const result = useLoad(() => api<Activity>("/activities/" + pathId(activityId!)), [activityId]);
  return (
    <Shell title={result.value?.card.title ?? "Shared session"} actions={<Link className="int-link" to="/community"><ArrowLeft size={15} aria-hidden="true" /> Back to community</Link>}>
      {result.error ? <p role="alert">This session is unavailable. It may have been removed or made private.</p> :
        !result.value ? <p role="status">Loading the shared session…</p> : (
          <>
            <p>{result.value.author.displayName} · @{result.value.author.handle}</p>
            <ActivityCard card={result.value.card} showTitle={false} />
          </>
        )}
    </Shell>
  );
}

type Notice = {
  id: string;
  kind: string;
  tripId: string;
  availableAt: string;
  readAt: string | null;
};
type Inbox = { items: Notice[]; unreadCount: number };
export function Notifications() {
  const [inbox, setInbox] = useState<Inbox>();
  const [offset, setOffset] = useState(0);
  const [unread, setUnread] = useState(false);
  const { act, error, pending } = useAction();
  const result = useLoad(
    () =>
      api<Inbox>(
        "/me/notifications?" + query({ limit: 20, offset, unreadOnly: unread }),
      ),
    [offset, unread],
  );
  const data = inbox ?? result.value;
  async function refresh() {
    setInbox(
      await api<Inbox>(
        "/me/notifications?" + query({ limit: 20, offset, unreadOnly: unread }),
      ),
    );
    window.dispatchEvent(new Event("astrogaze:inbox-change"));
  }
  useEffect(() => {
    const update = () => {
      void refresh().catch(() => undefined);
    };
    const timer = window.setInterval(update, 30000);
    window.addEventListener("focus", update);
    return () => {
      clearInterval(timer);
      window.removeEventListener("focus", update);
    };
    // The query parameters define the current inbox view.
  }, [offset, unread]);
  const labels: Record<string, string> = {
    departureReminder: "Departure reminder",
    scheduleRevisionReady: "Schedule revision ready",
    sessionCompleted: "Session completed",
  };
  return (
    <Shell title="Notifications">
      <Result error={error || result.error} waiting={!data} />
      {data && (
        <>
          <div className="int-inbox-toolbar">
          <p role="status">{data.unreadCount} unread</p>
          <button
            disabled={pending || !data.unreadCount}
            onClick={() =>
              void act(async () => {
                await api("/me/notifications/read-all", { method: "POST" });
                await refresh();
              })
            }
          >
            Mark all read
          </button>
          <label>
            <input
              type="checkbox"
              checked={unread}
              onChange={(e) => {
                setInbox(undefined);
                setOffset(0);
                setUnread(e.target.checked);
              }}
            />{" "}
            Unread only
          </label>
          </div>
          {data.items.length === 0 && <p>{unread ? "You’ve read all your notifications." : "No notifications here yet."}</p>}
          {data.items.map((n) => (
            <article key={n.id}>
              <h2>{labels[n.kind] ?? n.kind}</h2>
              <p>
                {instant(n.availableAt)} · {n.readAt ? "Read" : "Unread"}
              </p>
              <Link className="int-link" to={`/trip/${n.tripId}`}>Open trip <ArrowUpRight size={15} aria-hidden="true" /></Link>{" "}
              {!n.readAt && (
                <button
                  disabled={pending}
                  onClick={() =>
                    void act(async () => {
                      try {
                        await api(`/me/notifications/${n.id}/read`, {
                          method: "PUT",
                        });
                      } catch (e) {
                        if (!(e instanceof ApiError) || e.status !== 404)
                          throw e;
                      }
                      await refresh();
                    })
                  }
                >
                  Mark read
                </button>
              )}
            </article>
          ))}
          <button
            disabled={!offset}
            onClick={() => {
              setInbox(undefined);
              setOffset(offset - 20);
            }}
          >
            Previous
          </button>{" "}
          <button
            disabled={data.items.length !== 20}
            onClick={() => {
              setInbox(undefined);
              setOffset(offset + 20);
            }}
          >
            Next
          </button>
        </>
      )}
    </Shell>
  );
}

type Quiz = {
  version: string;
  questions: Array<{
    q_id: string;
    question: string;
    options: Array<{ text: string }>;
  }>;
};
type Darkness = {
  status: string;
  source: string | null;
  estimatedBortle: number | null;
};
type Report = { id: string; low: number; high: number; observedAt: string };
type Evidence = {
  conditions: {
    source: string;
    sourceKind?: string;
    status: string;
    validAt: string;
    measurements: Record<string, number | null> | null;
  };
  provisional: boolean;
  sky: {
    twilight: string;
    nextAstronomicalDusk: string | null;
    nextAstronomicalDawn: string | null;
  } & Partial<Record<string, string | number | null>>;
};
type Drive = {
  status: string;
  reason: string | null;
  distanceMeters: number | null;
  durationSeconds: number | null;
};
const weatherLabels: Record<string, [string, string]> = {
  temperatureC: ["Temperature", "°C"],
  dewPointC: ["Dew point", "°C"],
  cloudCoverPct: ["Cloud cover", "%"],
  windSpeedKmh: ["Wind", " km/h"],
  gustSpeedKmh: ["Wind gusts", " km/h"],
  humidityPct: ["Humidity", "%"],
  precipitationMm: ["Precipitation", " mm"],
  sunAltitudeDeg: ["Sun altitude", "°"],
  moonAltitudeDeg: ["Moon altitude", "°"],
  moonAzimuthDeg: ["Moon bearing", "°"],
  targetAltitudeDeg: ["Target altitude", "°"],
  targetAzimuthDeg: ["Target bearing", "°"],
  moonIlluminationPct: ["Moon illumination", "%"],
  moonSeparationDeg: ["Moon separation", "°"],
  seeingArcsec: ["Seeing", "″"],
  transparency: ["Transparency", ""],
  dustUgM3: ["Dust", " µg/m³"],
};

function bearing(value: string, maximum: number) {
  return value.trim() !== "" && Number.isFinite(Number(value)) && Math.abs(Number(value)) <= maximum;
}

export function Conditions() {
  const { act, error, pending } = useAction();
  const [quizRetry, setQuizRetry] = useState(0);
  const quiz = useLoad(() => api<Quiz>("/darkness/quiz", { public: true }), [quizRetry]);
  const [sites, setSites] = useState<Site[]>([]);
  const [site, setSite] = useState("");
  const [baseline, setBaseline] = useState<Darkness>();
  const [evidence, setEvidence] = useState<Evidence>();
  const [drive, setDrive] = useState<Drive>();
  const [records, setRecords] = useState<Report[]>();
  const [lastReport, setLastReport] = useState<Report>();
  const [position, setPosition] = useState({ lat: "36.4251", lon: "2.8782" });
  const [searchedPosition, setSearchedPosition] = useState<{ lat: number; lon: number }>();
  const [locating, setLocating] = useState(false);
  const [locationNotice, setLocationNotice] = useState("");
  const validPosition = bearing(position.lat, 90) && bearing(position.lon, 180);
  const coords = { lat: Number(position.lat), lon: Number(position.lon) };

  function updatePosition(next: typeof position) {
    setPosition(next);
    setLocationNotice("");
    setBaseline(undefined);
    setSites([]);
    setSite("");
    setSearchedPosition(undefined);
    setEvidence(undefined);
    setDrive(undefined);
    setLastReport(undefined);
  }

  function locate() {
    if (!navigator.geolocation) {
      setLocationNotice("Location is unavailable. Enter coordinates below.");
      return;
    }
    setLocating(true);
    setLocationNotice("");
    navigator.geolocation.getCurrentPosition(
      ({ coords: current }) => {
        updatePosition({ lat: current.latitude.toFixed(5), lon: current.longitude.toFixed(5) });
        setLocationNotice("Your current location is selected.");
        setLocating(false);
      },
      () => {
        setLocationNotice("Could not get your location. Enter coordinates below.");
        setLocating(false);
      },
      { timeout: 8000 },
    );
  }

  return (
    <Shell title="Sky conditions">
      <p className="int-page-intro">Find nearby observing sites, check their conditions, or log what you can see from your location.</p>
      <Result error={error} />
      <div className="int-conditions-grid">
        <div>
          <article className="int-conditions-card" aria-labelledby="conditions-location">
            <div className="int-card-heading">
              <div>
                <h2 id="conditions-location">Find observing sites</h2>
                <p>Check baseline darkness and sites near a position.</p>
              </div>
              <button type="button" disabled={locating || pending} onClick={locate}>
                <LocateFixed size={15} aria-hidden="true" /> {locating ? "Getting location…" : "Use my location"}
              </button>
            </div>
            {locationNotice && <p role="status">{locationNotice}</p>}
            <form className="int-card-form" onSubmit={event => {
              event.preventDefault();
              if (!validPosition) return;
              const { radius } = formData(event);
              void act(async () => {
                const [dark, nearby] = await Promise.all([
                  api<Darkness>("/darkness?" + query(coords), { public: true }),
                  api<Site[]>("/sites?" + query({ ...coords, radiusKm: Number(radius) })),
                ]);
                setSearchedPosition(coords);
                setBaseline(dark);
                setSites(nearby);
                setSite(nearby[0]?.id ?? "");
                setEvidence(undefined);
                setDrive(undefined);
              });
            }}>
              <div className="int-field-grid">
                <label>Latitude (°)
                  <input type="number" required step="any" min="-90" max="90" value={position.lat} disabled={pending || locating}
                    onChange={event => updatePosition({ ...position, lat: event.target.value })} />
                </label>
                <label>Longitude (°)
                  <input type="number" required step="any" min="-180" max="180" value={position.lon} disabled={pending || locating}
                    onChange={event => updatePosition({ ...position, lon: event.target.value })} />
                </label>
                <label>Search radius (km)
                  <input name="radius" type="number" step="any" min="0.05" max="20040" defaultValue="30" required />
                </label>
              </div>
              <button className="int-primary" disabled={pending || locating || !validPosition}>{pending ? "Working…" : "Find sites"}</button>
            </form>
            {baseline && <div className="int-evidence-result" role="status">
              <strong>{baseline.estimatedBortle == null ? "Baseline darkness unavailable" : `Baseline darkness · Bortle ${baseline.estimatedBortle}`}</strong>
              {baseline.source && <p>{baseline.source}</p>}
              {!sites.length && <p>No sites found in this radius. Try a wider search.</p>}
            </div>}
          </article>
          {site && searchedPosition && (
            <article className="int-conditions-card">
              <div className="int-card-heading">
                <div>
                  <h2>Site outlook</h2>
                  <p>Check weather and sky readings for a selected site.</p>
                </div>
              </div>
              <form className="int-card-form" onSubmit={event => {
                event.preventDefault();
                const d = formData(event);
                void act(async () => {
                  const at = d.at ? new Date(d.at) : new Date();
                  if (!Number.isFinite(at.getTime())) throw new Error("Choose a valid date and time.");
                  setEvidence(await api<Evidence>("/sites/" + pathId(site) + "/evidence", {
                    method: "POST",
                    body: { at: at.toISOString(), weather: d.weather, body: d.body || null },
                  }));
                });
              }}>
                <div className="int-field-grid int-field-grid--time">
                  <label>Observing site
                    <select value={site} disabled={pending} onChange={event => {
                      setSite(event.target.value);
                      setEvidence(undefined);
                      setDrive(undefined);
                    }}>
                      {sites.map(item => <option key={item.id} value={item.id}>{item.name}</option>)}
                    </select>
                  </label>
                  <label>Sky target
                    <select name="body" disabled={pending}>
                      <option value="">General sky conditions</option>
                      {["Moon", "Mercury", "Venus", "Mars", "Jupiter", "Saturn", "Uranus", "Neptune"].map(body => <option key={body}>{body}</option>)}
                    </select>
                  </label>
                </div>
                <Disclosure label="Forecast time and source">
                  <div className="int-field-grid int-field-grid--time">
                    <label>Date and time (optional)<input name="at" type="datetime-local" /></label>
                    <label>Weather source
                      <select name="weather">
                        <option value="live">Live forecast</option>
                        <option value="organizer">Archived records</option>
                      </select>
                    </label>
                  </div>
                  <p className="int-help">Times entered here use your device’s time zone. Leave the date empty for current conditions.</p>
                </Disclosure>
                <button className="int-primary" disabled={pending}>Check conditions</button>
              </form>
              {evidence && (
                <div className="int-evidence-result" aria-live="polite">
                  <strong>{evidence.conditions.status === "available" ? evidence.conditions.sourceKind === "organizerRecord" ? "Archived conditions" : "Forecast" : "Weather readings unavailable"}</strong>
                  <p>{evidence.conditions.source} · {instant(evidence.conditions.validAt)}{evidence.provisional ? " · Provisional" : ""}</p>
                  <dl>
                    {Object.entries({ ...evidence.conditions.measurements, ...evidence.sky }).map(([key, value]) => {
                      const metric = weatherLabels[key];
                      if (!metric || typeof value !== "number") return null;
                      const [label, unit] = metric;
                      return <div key={key}><dt>{label}</dt><dd>{value.toLocaleString(undefined, { maximumFractionDigits: 1 })}{unit}</dd></div>;
                    })}
                    {evidence.sky.twilight && <div><dt>Sky light</dt><dd>{evidence.sky.twilight === "day" ? "Daylight" : evidence.sky.twilight === "night" ? "Night" : `${evidence.sky.twilight} twilight`}</dd></div>}
                    {evidence.sky.nextAstronomicalDusk && <div><dt>Next astronomical dusk</dt><dd>{instant(evidence.sky.nextAstronomicalDusk)}</dd></div>}
                    {evidence.sky.nextAstronomicalDawn && <div><dt>Next astronomical dawn</dt><dd>{instant(evidence.sky.nextAstronomicalDawn)}</dd></div>}
                  </dl>
                </div>
              )}
              <Disclosure label="Estimate driving route" className="int-conditions-disclosure">
                <form className="int-card-form" onSubmit={event => {
                  event.preventDefault();
                  const d = formData(event);
                  void act(async () => setDrive(await api<Drive>("/sites/" + pathId(site) + "/route", {
                    method: "POST",
                    body: { origin: searchedPosition, accessPoint: { lat: Number(d.lat), lon: Number(d.lon) } },
                  })));
                }}>
                  <p className="int-help">Enter the coordinates of the parking or road access point.</p>
                  <div className="int-field-grid int-field-grid--time">
                    <label>Access latitude (°)<input name="lat" type="number" step="any" min="-90" max="90" required /></label>
                    <label>Access longitude (°)<input name="lon" type="number" step="any" min="-180" max="180" required /></label>
                  </div>
                  <button disabled={pending}>Estimate drive</button>
                </form>
                {drive && <p role="status">{drive.status === "available" && drive.distanceMeters != null && drive.durationSeconds != null
                  ? `${Math.round(drive.distanceMeters / 1000)} km · ${Math.round(drive.durationSeconds / 60)} min`
                  : "A driving estimate is unavailable for this access point."}</p>}
              </Disclosure>
            </article>
          )}
        </div>
        <article className="int-conditions-card" aria-labelledby="darkness-report">
          <div className="int-card-heading">
            <div>
              <h2 id="darkness-report">Darkness field report</h2>
              <p>Record what you can see from your current observing spot.</p>
            </div>
          </div>
          {validPosition && <p className="int-location-label"><MapPin size={14} aria-hidden="true" /> {coords.lat.toFixed(4)}°, {coords.lon.toFixed(4)}°</p>}
          {!validPosition && <p className="int-help">Enter valid coordinates before saving a report.</p>}
          {quiz.error ? (
            <div>
              <p role="alert">The field report questions could not load.</p>
              <button type="button" onClick={() => setQuizRetry(value => value + 1)}>Retry</button>
            </div>
          ) : quiz.value ? (
            <form className="int-card-form" onSubmit={event => {
              event.preventDefault();
              if (!validPosition) return;
              const form = event.currentTarget;
              const d = formData(event);
              const currentQuiz = quiz.value!;
              void act(async () => {
                const saved = await api<Report>("/darkness/reports", {
                  method: "POST",
                  body: {
                    ...coords, version: currentQuiz.version, observedAt: new Date().toISOString(),
                    answers: Object.fromEntries(currentQuiz.questions.map(question => [question.q_id, Number(d[question.q_id])])),
                  },
                });
                setLastReport(saved);
                setRecords(previous => previous ? [saved, ...previous] : undefined);
                form.reset();
              });
            }}>
              <div className="int-report-questions">
                {quiz.value.questions.map(question => (
                  <label key={question.q_id}>{question.question}
                    <select name={question.q_id} defaultValue="" required>
                      <option value="" disabled>Select an answer</option>
                      {question.options.map((option, index) => <option value={index} key={index}>{option.text}</option>)}
                    </select>
                  </label>
                ))}
              </div>
              <button className="int-primary" disabled={pending || locating || !validPosition}>Save field report</button>
            </form>
          ) : <p role="status">Loading field report questions…</p>}
          {lastReport && <p className="int-evidence-result" role="status">Report saved · Estimated Bortle {lastReport.low}–{lastReport.high}</p>}
          <Disclosure label="Previous reports" className="int-conditions-disclosure">
            {records ? records.length ? (
              <ul>
                {records.map(report => <li key={report.id}>{instant(report.observedAt)} · Estimated Bortle {report.low}–{report.high}</li>)}
              </ul>
            ) : <p>No field reports recorded yet.</p> : (
              <button type="button" disabled={pending} onClick={() => void act(async () => setRecords(await api<Report[]>("/me/darkness-reports")))}>Load previous reports</button>
            )}
          </Disclosure>
        </article>
      </div>
    </Shell>
  );
}
