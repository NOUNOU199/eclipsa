import {api,query as params} from "./api";

import type {
  BeginnerGoal,
  CatalogueObject,
  CategoryFilter,
  TargetCategory,
} from "../observation/types";

/**
 * Normalises user input and catalogue identifiers for tolerant matching:
 * "m 42" / "messier 42" / "M42" all become "m42"; "ngc 7000" -> "ngc7000".
 */
export function normalizeQuery(raw: string): string {
  let value = raw.toLowerCase().trim();
  value = value.replace(/messier\s*/g, "m");
  value = value.replace(/[^a-z0-9]/g, "");
  value = value.replace(/^m(\d+)$/, "m$1");
  return value;
}

type Row={id:string;name:string;commonName:string|null;sourceId:string;objectType:string;apparentMagnitude:number|null};
async function read(category:CategoryFilter,q:string,limit:number,offset=0,signal?:AbortSignal,bright=false){
 const rows=await api<Row[]>("/targets?"+params({category:category==="all"?"":category,q,limit,offset,bright}),{public:true,signal});
 return rows.map((row):CatalogueObject=>({id:row.id,catalogueId:row.sourceId,name:row.commonName||row.name,
  category:(["nebula","cluster","galaxy","star","planet","moon","constellation"] as const).find(c=>row.objectType.toLowerCase().includes(c))??"other",
  description:row.objectType,aliases:[row.name],nakedEye:row.apparentMagnitude!==null && row.apparentMagnitude<=6}));
}
export const catalogueService={
 async search({query,category,limit=7,signal}:{query:string;category:CategoryFilter;limit?:number;signal?:AbortSignal}){
 const items=await read(category,query,limit,0,signal);return {items,total:items.length};},
 async browse(category:CategoryFilter,page=0,size=8){const items=await read(category,"",size+1,page*size);return {items:items.slice(0,size),total:page*size+items.length,hasMore:items.length>size};},
 suggestForGoal(goal:BeginnerGoal){return read(categoryForBeginnerGoal(goal)??"all","",8,0,undefined,goal==="naked_eye_bright");}
};
export function categoryForBeginnerGoal(
  goal: BeginnerGoal
): TargetCategory | null {
  switch (goal) {
    case "planets":
      return "planet";
    case "galaxies":
      return "galaxy";
    case "nebulae":
      return "nebula";
    case "clusters":
      return "cluster";
    default:
      return null;
  }
}
