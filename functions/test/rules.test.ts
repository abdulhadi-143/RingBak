import { readFileSync } from "node:fs";
import { test, before, after } from "node:test";
import {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
  RulesTestEnvironment,
} from "@firebase/rules-unit-testing";

let testEnv: RulesTestEnvironment;

before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: "ringbak-rules-test",
    firestore: {
      rules: readFileSync("../firestore.rules", "utf8"),
    },
    database: {
      rules: readFileSync("../database.rules.json", "utf8"),
    },
  });
});

after(async () => {
  await testEnv?.cleanup();
});

test("unauthenticated user cannot read public university docs", async () => {
  const ctx = testEnv.unauthenticatedContext();
  await assertFails(
    ctx.firestore().doc("universities/mersin_ciftlikkoy").get()
  );
});

test("student can read stops and write own profile, but cannot write stops", async () => {
  const student = testEnv.authenticatedContext("student_1", {
    role: "student",
    uniId: "mersin_ciftlikkoy",
  });
  await assertSucceeds(
    student.firestore().doc("universities/mersin_ciftlikkoy/stops/s1").get()
  );
  await assertSucceeds(
    student.firestore().doc("users/student_1").set({ language: "tr" })
  );
  await assertFails(
    student
      .firestore()
      .doc("universities/mersin_ciftlikkoy/stops/s1")
      .set({ name: "Fake" })
  );
});

test("driver can write ONLY to assigned bus live node", async () => {
  const driver = testEnv.authenticatedContext("driver_1", {
    role: "driver",
    uniId: "mersin_ciftlikkoy",
    assignedBusId: "bus_pilot_01",
  });
  await assertSucceeds(
    driver
      .database()
      .ref("/live/mersin_ciftlikkoy/bus_pilot_01")
      .set({ lat: 36.79, lng: 33.99, ts: 12345 })
  );
  await assertFails(
    driver
      .database()
      .ref("/live/mersin_ciftlikkoy/bus_other")
      .set({ lat: 36.79, lng: 33.99, ts: 12345 })
  );
});

test("admin can manage own university but not another university", async () => {
  const admin = testEnv.authenticatedContext("admin_1", {
    role: "admin",
    uniId: "mersin_ciftlikkoy",
  });
  await assertSucceeds(
    admin
      .firestore()
      .doc("universities/mersin_ciftlikkoy/announcements/a1")
      .set({ severity: "info" })
  );
  await assertFails(
    admin
      .firestore()
      .doc("universities/other_uni/announcements/a1")
      .set({ severity: "info" })
  );
});
