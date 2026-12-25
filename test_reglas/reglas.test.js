import { after, before, beforeEach, test } from 'node:test';
import { readFileSync } from 'node:fs';
import {
  assertFails, assertSucceeds, initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection, deleteDoc, deleteField, doc, getDoc, getDocs, query, setDoc, updateDoc, where,
  writeBatch,
} from 'firebase/firestore';

let entorno;
const como = (uid) => entorno.authenticatedContext(uid).firestore();
const anonimo = () => entorno.unauthenticatedContext().firestore();

const lista = (cambios = {}) => ({
  nombre: 'Casa', duenoId: 'ana', miembros: ['ana'], grupos: {},
  creado: new Date(), modificado: new Date(), ...cambios,
});
const articulo = (cambios = {}) => ({
  nombre: 'Leche', cantidad: 2, unidad: 'l', grupoId: null, cogido: false,
  anadidoPor: 'ana', creado: new Date(), modificado: new Date(), ...cambios,
});

before(async () => {
  entorno = await initializeTestEnvironment({
    projectId: 'demo-mercachonda',
    firestore: { rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8') },
  });
});
after(() => entorno.cleanup());
beforeEach(async () => {
  await entorno.clearFirestore();
  await entorno.withSecurityRulesDisabled(async (c) => {
    const db = c.firestore();
    // "bea" es miembro; "carlos" no.
    await setDoc(doc(db, 'listas/l1'), lista({ miembros: ['ana', 'bea'] }));
    await setDoc(doc(db, 'listas/l1/articulos/a1'), articulo());
  });
});

test('solo se crean listas propias y sin otros miembros', async () => {
  await assertSucceeds(setDoc(doc(como('ana'), 'listas/n1'), lista()));
  await assertFails(setDoc(doc(como('ana'), 'listas/n2'), lista({ miembros: ['ana', 'bea'] })));
  await assertFails(setDoc(doc(como('bea'), 'listas/n3'), lista()));
  await assertFails(setDoc(doc(anonimo(), 'listas/n4'), lista()));
  await assertFails(setDoc(doc(como('ana'), 'listas/n5'), lista({ nombre: '' })));
});

test('solo los miembros leen la lista y sus artículos', async () => {
  for (const uid of ['ana', 'bea']) {
    await assertSucceeds(getDoc(doc(como(uid), 'listas/l1')));
    await assertSucceeds(getDocs(collection(como(uid), 'listas/l1/articulos')));
  }
  await assertFails(getDoc(doc(como('carlos'), 'listas/l1')));
  await assertFails(getDocs(collection(como('carlos'), 'listas/l1/articulos')));
  await assertFails(getDoc(doc(anonimo(), 'listas/l1')));
});

test('la consulta de "mis listas" funciona y no deja ver las de otros', async () => {
  const mias = (db, uid) => getDocs(query(collection(db, 'listas'), where('miembros', 'array-contains', uid)));
  await assertSucceeds(mias(como('bea'), 'bea'));
  await assertFails(mias(como('carlos'), 'ana'));
  await assertFails(getDocs(collection(como('ana'), 'listas')));
});

test('se puede consultar una lista que no existe', async () => {
  await assertSucceeds(getDoc(doc(como('ana'), 'listas/nada')));
  await assertFails(getDoc(doc(anonimo(), 'listas/nada')));
});

test('un miembro edita, pero no cambia el dueño ni los miembros', async () => {
  const ref = doc(como('bea'), 'listas/l1');
  await assertSucceeds(updateDoc(ref, { nombre: 'Piso' }));
  await assertSucceeds(updateDoc(ref, { 'grupos.g1': { nombre: 'Frutería', orden: 0 } }));
  await assertFails(updateDoc(ref, { duenoId: 'bea' }));
  await assertFails(updateDoc(ref, { miembros: ['bea'] }));
  await assertFails(updateDoc(doc(como('carlos'), 'listas/l1'), { miembros: ['ana', 'bea', 'carlos'] }));
});

test('solo el dueño borra la lista, junto con sus artículos', async () => {
  const borrar = (db) => {
    const lote = writeBatch(db);
    lote.delete(doc(db, 'listas/l1/articulos/a1'));
    lote.delete(doc(db, 'listas/l1'));
    return lote.commit();
  };
  await assertFails(borrar(como('bea')));
  await assertSucceeds(borrar(como('ana')));
});

test('los miembros gestionan artículos válidos', async () => {
  const db = como('bea');
  await assertSucceeds(setDoc(doc(db, 'listas/l1/articulos/a2'), articulo({ anadidoPor: 'bea' })));
  await assertSucceeds(updateDoc(doc(db, 'listas/l1/articulos/a1'), { cogido: true }));
  await assertSucceeds(deleteDoc(doc(db, 'listas/l1/articulos/a1')));
  await assertFails(setDoc(doc(db, 'listas/l1/articulos/a3'), articulo({ cantidad: 0 })));
  await assertFails(setDoc(doc(db, 'listas/l1/articulos/a4'), articulo({ unidad: 'arroba' })));
  await assertFails(setDoc(doc(db, 'listas/l1/articulos/a5'), articulo({ otro: 1 })));
  await assertFails(setDoc(doc(como('carlos'), 'listas/l1/articulos/a6'), articulo()));
});

test('el precio es opcional y son céntimos enteros positivos', async () => {
  const ref = doc(como('bea'), 'listas/l1/articulos/a1');
  await assertSucceeds(updateDoc(ref, { precioCentimos: 120 }));
  await assertSucceeds(updateDoc(ref, { precioCentimos: deleteField() }));
  for (const malo of [0, -5, 1.5, '120', 10000000]) {
    await assertFails(updateDoc(ref, { precioCentimos: malo }));
  }
  const producto = { nombre: 'Leche', unidad: 'l', grupo: null, precioCentimos: 95, modificado: new Date() };
  await assertSucceeds(setDoc(doc(como('ana'), 'usuarios/ana/productos/leche'), producto));
  await assertFails(setDoc(doc(como('ana'), 'usuarios/ana/productos/leche'), { ...producto, precioCentimos: 0 }));
});

test('los productos habituales son privados', async () => {
  const datos = { nombre: 'Leche', unidad: 'l', grupo: null, modificado: new Date() };
  await assertSucceeds(setDoc(doc(como('ana'), 'usuarios/ana/productos/leche'), datos));
  await assertFails(getDoc(doc(como('bea'), 'usuarios/ana/productos/leche')));
  await assertFails(setDoc(doc(como('bea'), 'usuarios/ana/productos/leche'), datos));
});
