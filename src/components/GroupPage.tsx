import type { CSSProperties } from "react";
import type { STRINGS } from "../i18n";
import type { GroupMember, GroupView } from "../model/group";
import { roleOf } from "../model/view";

type Props = {
  group: GroupView;
  t: (typeof STRINGS)["fr"];
  onBack: () => void;
  /** Ouvre la fiche d'un membre dans la liste. */
  onGoTo: (id: string) => void;
};

/** Page d'un groupe (une maison, une faction…) : ce qu'on en sait et ses membres connus à la position choisie. */
export function GroupPage({ group, t, onBack, onGoTo }: Props) {
  const color = (group.hex ? { "--c": group.hex } : {}) as CSSProperties;
  const details: [string, string | undefined][] = [
    [t.groupWords, group.words && `« ${group.words} »`],
    [t.groupSeat, group.seat],
    [t.groupRegion, group.region],
  ];
  const sections: [string, GroupMember[]][] = [
    [t.groupMembers, group.members],
    [t.groupByMarriage, group.byMarriage],
    [t.groupSworn, group.sworn],
    [t.groupFormer, group.former],
  ];
  const empty = sections.every(([, list]) => list.length === 0);

  return (
    <div className="settings group-page" style={color}>
      <div className="topbar">
        <button className="iconbtn" onClick={onBack}>
          ‹ {t.back}
        </button>
      </div>
      <p className="eyebrow">{t.groupRoles[roleOf(group.kind)]}</p>
      <h1 className="group-name">{group.name}</h1>

      {details.some(([, value]) => value) && (
        <dl className="card-details">
          {details.map(
            ([label, value]) =>
              value && (
                <div key={label}>
                  <dt>{label}</dt>
                  <dd>{value}</dd>
                </div>
              ),
          )}
        </dl>
      )}
      {group.facts.map((fact) => (
        <p key={fact} className="help">
          {fact}
        </p>
      ))}

      {empty && <p className="help">{t.groupNoMembers}</p>}
      {sections.map(
        ([title, list]) =>
          list.length > 0 && (
            <section key={title} className="setting">
              <h2>
                {title} · {list.length}
              </h2>
              <ul className="members">
                {list.map((member) => (
                  <li key={member.id}>
                    <button className="link" onClick={() => onGoTo(member.id)}>
                      {member.name}
                    </button>
                  </li>
                ))}
              </ul>
            </section>
          ),
      )}
    </div>
  );
}
