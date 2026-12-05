import ObservingSession from "../observation/ObservingSession";
import { createEmptyRequest, makeTarget } from "../observation/defaults";
import {
  fromGear,
  type Gear as FieldGear,
} from "../services/equipmentProfileService";
import { useEffect, useRef, useState } from "react";
import { Link, useNavigate, useParams } from "react-router-dom";
import { authService } from "../auth/authService";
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
          : navigate("/dashboard", { replace: true }),
      (e) => setError(message(e)),
    );
  }, [navigate]);
  return (
    <main className="integrated">
      <h1>{recovery ? "Choose a new password" : "Confirming your sign-in"}</h1>
      <Result error={error} waiting={!recovery} />
      {recovery && (
        <form
          onSubmit={(e) => {
            e.preventDefault();
            const d = formData(e);
            setPending(true);
            void authService
              .updatePassword(d.password, recovery.access_token)
              .then(
                () => navigate("/signin", { replace: true }),
                (e) => setError(message(e)),
              )
              .finally(() => setPending(false));
          }}
        >
          <label>
            New password
            <input name="password" type="password" required minLength={8} />
          </label>
          <button disabled={pending}>Update password</button>
        </form>
      )}
      <Link to="/signin">Back to sign in</Link>
    </main>
  );
}
export function Recover() {
  const [notice, setNotice] = useState("");
  const [error, setError] = useState("");
  const [pending, setPending] = useState(false);
  return (
    <main className="integrated">
      <h1>Reset password</h1>
      <Result error={error} />
      {notice && <p role="status">{notice}</p>}
      <form
        onSubmit={(e) => {
          e.preventDefault();
          const { email } = formData(e);
          setPending(true);
          setError("");
          void authService
            .recover(email)
            .then(
              () => setNotice("Check your email for the recovery link."),
              (e) => setError(message(e)),
            )
            .finally(() => setPending(false));
        }}
      >
        <label>
          Email
          <input name="email" type="email" required />
        </label>
        <button disabled={pending}>Send recovery email</button>
      </form>
      <Link to="/signin">Back to sign in</Link>
    </main>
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
  weather: { status: string; source: string } | null;
  weatherAgeSeconds: number | null;
  warnings: string[];
  equipmentActions: string[];
  pending: Revision | null;
};
type Preview = { previewId: string; audience: string; card: Card };

export function TripPage() {
  const { tripId } = useParams();
  const section = "/trips/" + pathId(tripId!);
  const [revision, setRevision] = useState(0);
  const [updated, setUpdated] = useState<Trip>();
  const [preview, setPreview] = useState<Preview>();
  const [published, setPublished] = useState<Activity | null>();
  const [target, setTarget] = useState("");
  const [queued, setQueued] = useState<Event | null>(null);
  const [time, setTime] = useState("");
  const [notice, setNotice] = useState("");
  const { error, pending, act } = useAction();
  const data = useLoad(
    () => api<Summary>(section + "/summary"),
    [section, revision],
  );
  const live = useLoad(() => api<Live>(section + "/live"), [section, revision]);
  const trip =
    updated?.id === tripId && updated
      ? updated
      : (live.value?.trip ?? data.value?.trip);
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
    setTime("");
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
  function send(kind: string, extra: Partial<Event> = {}) {
    return sync({
      kind,
      clientEventId: crypto.randomUUID(),
      occurredAt: time || new Date().toISOString(),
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
          <p>
            Phase <strong>{trip.phase}</strong> · Schedule version{" "}
            {trip.scheduleVersion}
          </p>
          <Link to={`/plan/${trip.planId}/compare?run=${trip.comparisonId}`}>
            Open original comparison
          </Link>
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
                siteId={accepted.site.id}
                session={{
                  arrivedAt: trip.session.startedAt,
                  observedTargetIds: trip.completed,
                }}
                activeSince={trip.session.activeSince}
                recordedSeconds={trip.session.recordedActiveSeconds}
                blocks={blocks}
                equipmentActions={live.value?.equipmentActions ?? []}
                saving={pending || !!queued || trip.phase !== "observing"}
                onToggle={(id) =>
                  void act(() => send("complete", { planTargetId: id }))
                }
              />
            </section>
          )}
          {live.value && (
            <article>
              <h2>Flight Deck</h2>
              <p>
                Now {name(live.value.now?.planTargetId) || "—"} · Next{" "}
                {name(live.value.next?.planTargetId) || "—"}
              </p>
              <p>
                {live.value.usableMinutes} usable minutes · Weather{" "}
                {live.value.weather?.status ?? "unknown"}{" "}
                {live.value.weather?.source}{" "}
                {live.value.weatherAgeSeconds != null
                  ? `· ${Math.round(live.value.weatherAgeSeconds / 60)} min old`
                  : ""}
              </p>
              {live.value.pointing && (
                <p>
                  Altitude {live.value.pointing.altitudeDeg.toFixed(1)}° ·
                  Azimuth {live.value.pointing.azimuthDeg.toFixed(1)}°
                </p>
              )}
              <p>
                {[...live.value.warnings, ...live.value.equipmentActions].join(
                  " · ",
                )}
              </p>
              <ol>
                {live.value.accepted.slots.map((s) => (
                  <li key={s.kind + s.startsAt}>
                    {s.kind} {name(s.planTargetId)} ·{" "}
                    {instant(s.startsAt, trip.timeZone)}
                  </li>
                ))}
              </ol>
              <button
                onClick={() => {
                  setUpdated(undefined);
                  setRevision((x) => x + 1);
                }}
              >
                Refresh Flight Deck
              </button>
            </article>
          )}
          {!trip.finishedAt && (
            <article>
              <h2>Trip actions</h2>
              <label>
                Event time override (ISO with UTC offset)
                <input
                  value={time}
                  placeholder="Leave blank for now"
                  onChange={(e) => setTime(e.target.value)}
                />
              </label>
              <div className="int-row">
                {(actions[trip.phase] ?? []).map((kind) => (
                  <button
                    key={kind}
                    disabled={pending || !!queued}
                    onClick={() => void act(() => send(kind))}
                  >
                    {(
                      {
                        ready: "Ready to observe",
                        arrive: "Mark arrival",
                        finish: "Finish trip",
                      } as Record<string, string>
                    )[kind] ?? kind}
                  </button>
                ))}
              </div>
              {trip.phase === "observing" && (
                <>
                  <label>
                    Requested target
                    <select
                      value={target}
                      onChange={(e) => setTarget(e.target.value)}
                    >
                      <option value="">Choose target</option>
                      {data.value?.targets.map((t) => (
                        <option key={t.id} value={t.id}>
                          {name(t.id)}
                        </option>
                      ))}
                    </select>
                  </label>
                  <div className="int-row">
                    {[
                      "complete",
                      "skip",
                      "startExposure",
                      "interruptExposure",
                    ].map((kind) => (
                      <button
                        key={kind}
                        disabled={!target || pending || !!queued}
                        onClick={() =>
                          void act(() => send(kind, { planTargetId: target }))
                        }
                      >
                        {kind}
                      </button>
                    ))}
                  </div>
                </>
              )}
              {(trip.phase === "observing" || trip.phase === "paused") && (
                <>
                  <form
                    className="int-row"
                    onSubmit={(e) => {
                      e.preventDefault();
                      const d = formData(e);
                      void act(() => send("note", { note: d.note }));
                    }}
                  >
                    <label>
                      Field note
                      <input name="note" required maxLength={2000} />
                    </label>
                    <button disabled={pending || !!queued}>Record note</button>
                  </form>
                  <form
                    className="int-row"
                    onSubmit={(e) => {
                      e.preventDefault();
                      const d = formData(e);
                      void act(() =>
                        send("reportObstruction", {
                          sector: {
                            azimuthFromDeg: Number(d.from),
                            azimuthToDeg: Number(d.to),
                            minimumClearAltitudeDeg: Number(d.alt),
                          },
                        }),
                      );
                    }}
                  >
                    <label>
                      Obstruction start°
                      <input
                        type="number"
                        min="0"
                        max="360"
                        name="from"
                        required
                      />
                    </label>
                    <label>
                      Obstruction end°
                      <input
                        type="number"
                        min="0"
                        max="360"
                        name="to"
                        required
                      />
                    </label>
                    <label>
                      Minimum clear altitude°
                      <input
                        type="number"
                        min="0"
                        max="90"
                        name="alt"
                        required
                      />
                    </label>
                    <button disabled={pending || !!queued}>
                      Report obstruction
                    </button>
                  </form>
                  <form
                    className="int-row"
                    onSubmit={(e) => {
                      e.preventDefault();
                      const d = formData(e);
                      void act(async () => {
                        await api(section + "/revisions", {
                          method: "POST",
                          body: {
                            expectedScheduleVersion: trip.scheduleVersion,
                            fromAt: time || new Date().toISOString(),
                            reason: d.reason,
                          },
                        });
                        setRevision((x) => x + 1);
                      });
                    }}
                  >
                    <label>
                      Revision reason
                      <input name="reason" maxLength={200} required />
                    </label>
                    <button disabled={pending || !!queued}>
                      Propose revision
                    </button>
                  </form>
                </>
              )}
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
            <h2>Recorded events</h2>
            <ul>
              {data.value?.events.map((e) => (
                <li key={e.clientEventId}>
                  {e.kind} · {instant(e.occurredAt, trip.timeZone)} {e.note}
                </li>
              ))}
            </ul>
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
    <Shell title="Observer profile">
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
          <article>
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
              Avatar URL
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
            <button disabled={pending}>Save profile</button>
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
  const [selected, setSelected] = useState<Activity>();
  const initial = useLoad(() => api<ActivityPage>("/feed"), []);
  const currentFeed = feed ?? initial.value;
  async function open(handle: string) {
    setSelected(undefined);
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
        <ul>
          {data.items.map((a) => (
            <li key={a.id}>
              <button
                onClick={() =>
                  void act(async () => {
                    setSelected(undefined);
                    setSelected(
                      await api<Activity>("/activities/" + pathId(a.id)),
                    );
                  })
                }
              >
                {a.card.title} · {a.author.displayName}
              </button>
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
    <Shell title="Community">
      <Result error={error || initial.error} waiting={!initial.value} />
      <form
        className="int-row"
        onSubmit={(e) => {
          e.preventDefault();
          const d = formData(e);
          void act(async () =>
            setResults(
              await api<Observer[]>("/observers?" + query({ q: d.search })),
            ),
          );
        }}
      >
        <label>
          Find observers
          <input name="search" />
        </label>
        <button disabled={pending}>Search community</button>
      </form>
      {results.map((r) => (
        <button key={r.handle} onClick={() => void act(() => open(r.handle))}>
          {r.displayName} · @{r.handle}
        </button>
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
      {selected && <ActivityCard card={selected.card} />}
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
          {data.items.length === 0 && <p>No notifications here yet.</p>}
          {data.items.map((n) => (
            <article key={n.id}>
              <h2>{labels[n.kind] ?? n.kind}</h2>
              <p>
                {instant(n.availableAt)} · {n.readAt ? "Read" : "Unread"}
              </p>
              <Link to={`/trip/${n.tripId}`}>Open trip</Link>{" "}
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
    status: string;
    validAt: string;
    measurements: Record<string, number | null> | null;
  };
  provisional: boolean;
  sky: Record<string, number | null>;
};
type Drive = {
  status: string;
  reason: string | null;
  distanceMeters: number | null;
  durationSeconds: number | null;
};
export function Conditions() {
  const { act, error, pending } = useAction();
  const quiz = useLoad(() => api<Quiz>("/darkness/quiz", { public: true }), []);
  const [sites, setSites] = useState<Site[]>([]);
  const [site, setSite] = useState("");
  const [baseline, setBaseline] = useState<Darkness>();
  const [evidence, setEvidence] = useState<Evidence>();
  const [drive, setDrive] = useState<Drive>();
  const [records, setRecords] = useState<Report[]>();
  const [coords, setCoords] = useState({ lat: 36.4251, lon: 2.8782 });
  return (
    <Shell title="Sky conditions and darkness">
      <Result error={error || quiz.error} />
      <form
        className="int-row"
        onSubmit={(e) => {
          e.preventDefault();
          const d = formData(e);
          void act(async () => {
            const [dark, nearby] = await Promise.all([
              api<Darkness>("/darkness?" + query(coords), { public: true }),
              api<Site[]>(
                "/sites?" + query({ ...coords, radiusKm: Number(d.radius) }),
              ),
            ]);
            setBaseline(dark);
            setSites(nearby);
            setSite(nearby[0]?.id ?? "");
            setEvidence(undefined);
            setDrive(undefined);
          });
        }}
      >
        <label>
          Latitude
          <input
            type="number"
            required
            step="any"
            min="-90"
            max="90"
            value={coords.lat}
            onChange={(e) =>
              setCoords({ ...coords, lat: Number(e.target.value) })
            }
          />
        </label>
        <label>
          Longitude
          <input
            type="number"
            required
            step="any"
            min="-180"
            max="180"
            value={coords.lon}
            onChange={(e) =>
              setCoords({ ...coords, lon: Number(e.target.value) })
            }
          />
        </label>
        <label>
          Radius in km
          <input
            name="radius"
            type="number"
            step="any"
            min="0.05"
            defaultValue="30"
          />
        </label>
        <button disabled={pending}>Find sky darkness and sites</button>
      </form>
      {baseline && (
        <p>
          Baseline darkness · Bortle {baseline.estimatedBortle ?? "unknown"} ·{" "}
          {baseline.source ?? baseline.status}
        </p>
      )}
      {sites.length > 0 && (
        <article>
          <form
            className="int-row"
            onSubmit={(e) => {
              e.preventDefault();
              const d = formData(e);
              void act(async () =>
                setEvidence(
                  await api<Evidence>("/sites/" + pathId(site) + "/evidence", {
                    method: "POST",
                    body: {
                      at: d.at || new Date().toISOString(),
                      weather: d.weather,
                      body: d.body || null,
                    },
                  }),
                ),
              );
            }}
          >
            <label>
              Site
              <select
                value={site}
                onChange={(e) => {
                  setSite(e.target.value);
                  setEvidence(undefined);
                  setDrive(undefined);
                }}
              >
                {sites.map((s) => (
                  <option key={s.id} value={s.id}>
                    {s.name}
                  </option>
                ))}
              </select>
            </label>
            <label>
              Forecast time with UTC offset
              <input name="at" placeholder="Leave blank for now" />
            </label>
            <label>
              Solar system target
              <select name="body">
                <option value="">Sky overview</option>
                {[
                  "Moon",
                  "Mercury",
                  "Venus",
                  "Mars",
                  "Jupiter",
                  "Saturn",
                  "Uranus",
                  "Neptune",
                ].map((body) => (
                  <option key={body}>{body}</option>
                ))}
              </select>
            </label>
            <label>
              Weather source
              <select name="weather">
                <option value="live">Live forecast</option>
                <option value="organizer">Organizer records</option>
              </select>
            </label>
            <button disabled={pending}>Get site conditions</button>
          </form>
          {evidence && (
            <>
              <p>
                {evidence.conditions.source} · {evidence.conditions.status} ·{" "}
                {instant(evidence.conditions.validAt)}
                {evidence.provisional ? " · Provisional" : ""}
              </p>
              <dl>
                {Object.entries({
                  ...evidence.conditions.measurements,
                  ...evidence.sky,
                }).map(([key, value]) => (
                  <div key={key}>
                    <dt>{key}</dt>
                    <dd>{value ?? "Unknown"}</dd>
                  </div>
                ))}
              </dl>
            </>
          )}
          <form
            className="int-row"
            onSubmit={(e) => {
              e.preventDefault();
              const d = formData(e);
              void act(async () => {
                setDrive(
                  await api<Drive>("/sites/" + pathId(site) + "/route", {
                    method: "POST",
                    body: {
                      origin: coords,
                      accessPoint: { lat: Number(d.lat), lon: Number(d.lon) },
                    },
                  }),
                );
              });
            }}
          >
            <label>
              Access latitude
              <input
                name="lat"
                type="number"
                step="any"
                min="-90"
                max="90"
                required
              />
            </label>
            <label>
              Access longitude
              <input
                name="lon"
                type="number"
                step="any"
                min="-180"
                max="180"
                required
              />
            </label>
            <button disabled={pending}>Estimate driving route</button>
          </form>
          {drive && (
            <p>
              {drive.status === "available"
                ? `${Math.round((drive.distanceMeters ?? 0) / 1000)} km · ${Math.round((drive.durationSeconds ?? 0) / 60)} min`
                : drive.reason}
            </p>
          )}
        </article>
      )}
      {quiz.value && (
        <article>
          <h2>Darkness field report</h2>
          <form
            onSubmit={(e) => {
              e.preventDefault();
              const d = formData(e);
              void act(async () => {
                await api("/darkness/reports", {
                  method: "POST",
                  body: {
                    ...coords,
                    version: quiz.value!.version,
                    observedAt: new Date().toISOString(),
                    answers: Object.fromEntries(
                      quiz.value!.questions.map((q) => [
                        q.q_id,
                        Number(d[q.q_id]),
                      ]),
                    ),
                  },
                });
                setRecords(await api<Report[]>("/me/darkness-reports"));
              });
            }}
          >
            {quiz.value.questions.map((q) => (
              <label key={q.q_id}>
                {q.question}
                <select name={q.q_id} required>
                  <option value="">Choose answer</option>
                  {q.options.map((o, i) => (
                    <option value={i} key={i}>
                      {o.text}
                    </option>
                  ))}
                </select>
              </label>
            ))}
            <button disabled={pending}>Save darkness report</button>
          </form>
          <button
            disabled={pending}
            onClick={() =>
              void act(async () =>
                setRecords(await api<Report[]>("/me/darkness-reports")),
              )
            }
          >
            Load my reports
          </button>
          {records?.map((r) => (
            <p key={r.id}>
              {instant(r.observedAt)} · Estimated Bortle {r.low}–{r.high}
            </p>
          ))}
        </article>
      )}
    </Shell>
  );
}
