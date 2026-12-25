import { after, before, beforeEach, test } from 'node:test';
import { readFileSync } from 'node:fs';
import {
  assertFails, assertSucceeds, initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  arrayRemove, arrayUnion, collection, deleteDoc, deleteField, doc, getDoc, getDocs, query, setDoc, updateDoc, where,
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

const CODIGO = 'ABCD2345';
const dia = 24 * 3600 * 1000;
// Lo que hace la app al entrar con un código.
const entrar = (uid, codigo, cambios = {}) => updateDoc(doc(como(uid), 'listas/l1'), {
  miembros: arrayUnion(uid), [`nombres.${uid}`]: uid, [`entradas.${uid}`]: codigo, ...cambios,
});
const invitar = (uid, { codigo = CODIGO, caduca = new Date(Date.now() + 7 * dia) } = {}) => {
  const db = como(uid);
  const lote = writeBatch(db);
  lote.set(doc(db, 'invitaciones', codigo), { listaId: 'l1', creadoPor: uid, caduca });
  lote.update(doc(db, 'listas/l1'), { invitacion: { codigo, caduca }, [`nombres.${uid}`]: uid });
  return lote.commit();
};

test('solo el dueño invita, y los códigos no se pueden listar', async () => {
  await assertFails(invitar('bea'));
  await assertFails(invitar('carlos'));
  await assertFails(invitar('ana', { codigo: 'corto' }));
  await assertSucceeds(invitar('ana'));
  await assertSucceeds(getDoc(doc(como('carlos'), 'invitaciones', CODIGO)));
  await assertFails(getDoc(doc(anonimo(), 'invitaciones', CODIGO)));
  await assertFails(getDocs(collection(como('carlos'), 'invitaciones')));
  await assertFails(updateDoc(doc(como('bea'), 'listas/l1'), { invitacion: { codigo: 'ZZZZ9999' } }));
});

test('se entra con el código y se gana acceso', async () => {
  await assertFails(entrar('carlos', CODIGO));
  await invitar('ana');
  await assertFails(entrar('carlos', 'ZZZZ9999'));
  await assertFails(getDoc(doc(como('carlos'), 'listas/l1')));
  await assertSucceeds(entrar('carlos', CODIGO));
  await assertSucceeds(getDocs(collection(como('carlos'), 'listas/l1/articulos')));
});

test('no se entra sin escribir el código aunque otro lo usara antes', async () => {
  await invitar('ana');
  await entrar('carlos', CODIGO);
  await assertFails(updateDoc(doc(como('dani'), 'listas/l1'), { miembros: arrayUnion('dani') }));
});

test('al entrar no se puede cambiar nada más ni meter a otros', async () => {
  await invitar('ana');
  await assertFails(entrar('carlos', CODIGO, { nombre: 'Mía' }));
  await assertFails(entrar('carlos', CODIGO, { duenoId: 'carlos' }));
  await assertFails(entrar('carlos', CODIGO, { miembros: arrayUnion('carlos', 'dani') }));
  await assertFails(entrar('carlos', CODIGO, { miembros: ['carlos'] }));
  await assertFails(entrar('carlos', CODIGO, { 'nombres.ana': 'Tonta' }));
});

test('un código caducado o anulado no vale', async () => {
  await invitar('ana', { caduca: new Date(Date.now() - 1000) });
  await assertFails(entrar('carlos', CODIGO));
  await invitar('ana', { codigo: 'WXYZ6789' });
  await assertFails(entrar('carlos', CODIGO));
  await assertSucceeds(updateDoc(doc(como('ana'), 'listas/l1'), { invitacion: deleteField() }));
  await assertFails(entrar('carlos', 'WXYZ6789'));
});

test('un miembro puede salir, pero no echar a otros', async () => {
  const ref = doc(como('bea'), 'listas/l1');
  await assertFails(updateDoc(ref, { miembros: arrayRemove('ana') }));
  await assertFails(updateDoc(ref, { 'nombres.ana': 'Otra' }));
  await assertSucceeds(updateDoc(ref, { 'nombres.bea': 'Bea' }));
  await assertSucceeds(updateDoc(ref, { miembros: arrayRemove('bea'), 'nombres.bea': deleteField(), 'entradas.bea': deleteField() }));
  await assertFails(getDoc(ref));
});

test('el dueño echa a un miembro, que no puede volver', async () => {
  await invitar('ana');
  await entrar('carlos', CODIGO);
  const db = como('ana');
  const lote = writeBatch(db);
  lote.update(doc(db, 'listas/l1'), {
    miembros: arrayRemove('carlos'), 'nombres.carlos': deleteField(), 'entradas.carlos': deleteField(), invitacion: deleteField(),
  });
  lote.delete(doc(db, 'invitaciones', CODIGO));
  await assertSucceeds(lote.commit());
  await assertFails(getDoc(doc(como('carlos'), 'listas/l1')));
  await assertFails(entrar('carlos', CODIGO));
  // Ni puede salirse ni añadir a quien quiera sin invitación.
  await assertFails(updateDoc(doc(db, 'listas/l1'), { miembros: arrayRemove('ana') }));
  await assertFails(updateDoc(doc(db, 'listas/l1'), { miembros: arrayUnion('dani') }));
});

test('nadie borra ni pisa el código de otro', async () => {
  await invitar('ana');
  await assertFails(deleteDoc(doc(como('carlos'), 'invitaciones', CODIGO)));
  await entorno.withSecurityRulesDisabled((c) => setDoc(doc(c.firestore(), 'listas/l2'), lista({ duenoId: 'carlos', miembros: ['carlos'] })));
  await assertFails(setDoc(doc(como('carlos'), 'invitaciones', CODIGO), { listaId: 'l2', creadoPor: 'carlos', caduca: new Date() }));
  await assertSucceeds(deleteDoc(doc(como('ana'), 'invitaciones', 'NQEX2222')));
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
