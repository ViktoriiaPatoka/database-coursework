const database = require("../db/connection");
const runDBCommand = database.runDBCommand;

const definitions = {
  train_category: {
    label: "Категорії потягів",
    table: "train_category",
    pk: "category_id",
    fields: [
      {
        name: "category_name",
        label: "Назва",
        type: "text",
        required: true,
      },
      {
        name: "average_speed",
        label: "Середня швидкість, км/год",
        type: "number",
        required: true,
      },
      {
        name: "service_description",
        label: "Опис послуг",
        type: "text",
      },
    ],
  },
  train: {
    label: "Потяги",
    table: "train",
    pk: "train_id",
    fields: [
      {
        name: "category_id",
        label: "Категорія",
        type: "select",
        source: "train_category", // замість звичайного текстового поля - список для вибору
        sourceId: "category_id",
        sourceLabel: "category_name",
        required: true,
      },
      {
        name: "train_number",
        label: "Номер потяга",
        type: "text",
        required: true,
      },
      {
        name: "route_name",
        label: "Назва маршруту",
        type: "text",
        required: true,
      },
      {
        name: "departure_station",
        label: "Станція відправлення",
        type: "text",
        required: true,
      },
      {
        name: "arrival_station",
        label: "Станція призначення",
        type: "text",
        required: true,
      },
      {
        name: "travel_time",
        label: "Тривалість (напр. 08 год 30 хв)",
        type: "text",
      },
    ],
  },
  route_station: {
    label: "Зупинки маршрутів",
    table: "route_station",
    pk: "route_station_id",
    fields: [
      {
        name: "train_id",
        label: "Потяг",
        type: "select",
        source: "train",
        sourceId: "train_id",
        sourceLabel: "train_number",
        required: true,
      },
      {
        name: "station_name",
        label: "Назва станції",
        type: "text",
        required: true,
        suggestions: true,
      },
      {
        name: "stop_order",
        label: "Порядок зупинки",
        type: "number",
        required: true,
      },
      {
        name: "arrival_time",
        label: "Прибуття",
        type: "time",
      },
      {
        name: "departure_time",
        label: "Відправлення",
        type: "time",
      },
      {
        name: "stop_duration_minutes",
        label: "Стоянка, хв",
        type: "number",
        required: true,
      },
      {
        name: "distance_from_start_km",
        label: "Відстань, км",
        type: "number",
        required: true,
      },
    ],
  },
  trip: {
    label: "Рейси",
    table: "trip",
    pk: "trip_id",
    fields: [
      {
        name: "train_id",
        label: "Потяг",
        type: "select",
        source: "train",
        sourceId: "train_id",
        sourceLabel: "train_number",
        required: true,
      },
      {
        name: "departure_datetime",
        label: "Відправлення",
        type: "datetime-local",
        required: true,
      },
      {
        name: "arrival_datetime",
        label: "Прибуття",
        type: "datetime-local",
        required: true,
      },
      {
        name: "status",
        label: "Стан",
        type: "select",
        options: ["заплановано", "у дорозі", "завершено", "скасовано"],
        required: true,
      },
    ],
  },
  carriage_type: {
    label: "Типи вагонів",
    table: "carriage_type",
    pk: "carriage_type_id",
    fields: [
      {
        name: "type_name",
        label: "Тип",
        type: "text",
        required: true,
      },
      {
        name: "seats_capacity",
        label: "Місткість",
        type: "number",
        required: true,
      },
      {
        name: "bedding_cost",
        label: "Білизна, грн",
        type: "number",
        required: true,
      },
      {
        name: "has_air_conditioning",
        label: "Кондиціонер",
        type: "checkbox",
      },
      {
        name: "has_power_outlets",
        label: "Розетки",
        type: "checkbox",
      },
    ],
  },
  carriage: {
    label: "Вагони",
    table: "carriage",
    pk: "carriage_id",
    fields: [
      {
        name: "train_id",
        label: "Потяг",
        type: "select",
        source: "train",
        sourceId: "train_id",
        sourceLabel: "train_number",
        required: true,
      },
      {
        name: "carriage_type_id",
        label: "Тип вагона",
        type: "select",
        source: "carriage_type",
        sourceId: "carriage_type_id",
        sourceLabel: "type_name",
        required: true,
      },
      {
        name: "carriage_number_in_train",
        label: "Номер у потязі",
        type: "number",
        required: true,
      },
      {
        name: "factory_number",
        label: "Заводський номер",
        type: "text",
      },
      {
        name: "build_year",
        label: "Рік випуску",
        type: "number",
      },
      {
        name: "last_inspection_date",
        label: "Останній огляд",
        type: "date",
      },
      {
        name: "status",
        label: "Стан",
        type: "select",
        options: ["справний", "ремонт", "списаний"],
        required: true,
      },
    ],
  },
  seat: {
    label: "Місця",
    table: "seat",
    pk: "seat_id",
    fields: [
      {
        name: "carriage_id",
        label: "Вагон",
        type: "select",
        source: "carriage",
        sourceId: "carriage_id",
        sourceLabel: "carriage_number_in_train",
        sourceQuery: `SELECT c.carriage_id AS id,
            CONCAT('Потяг ', t.train_number, ' — вагон №', c.carriage_number_in_train,
              ' (', t.route_name, ')') AS label
          FROM carriage c JOIN train t ON t.train_id = c.train_id
          ORDER BY t.train_number, c.carriage_number_in_train`,
        required: true,
      },
      {
        name: "seat_number",
        label: "Номер місця",
        type: "number",
        required: true,
      },
      {
        name: "seat_location",
        label: "Розташування",
        type: "select",
        options: ["нижнє", "верхнє", "сидяче"],
        required: true,
      },
      {
        name: "seat_type",
        label: "Тип місця",
        type: "text",
      },
      {
        name: "floor_number",
        label: "Поверх",
        type: "number",
      },
      {
        name: "is_accessible_for_disabled",
        label: "Доступне місце",
        type: "checkbox",
      },
      {
        name: "price",
        label: "Базова ціна, грн",
        type: "number",
        required: true,
      },
      {
        name: "is_available",
        label: "Доступне для продажу",
        type: "checkbox",
      },
    ],
  },
};

// функція відповідає за завантаження адміністративної сторінки
exports.page = async function (req, res) {
  try {
    const resources = [];
    const stationOptions = await runDBCommand(
      `SELECT station_name AS label FROM route_station
       UNION
       SELECT departure_station AS label FROM train
       UNION
       SELECT arrival_station AS label FROM train
       ORDER BY label`,
    );
    const keys = Object.keys(definitions);

    for (let i = 0; i < keys.length; i++) {
      const key = keys[i];
      const def = definitions[key];
      const selects = [];

      for (let j = 0; j < def.fields.length; j++) {
        if (!def.fields[j].virtual) {
          selects.push(def.fields[j].name);
        }
      }

      const rows = await runDBCommand(
        `SELECT ${def.pk}, ${selects.join(", ")} FROM ${def.table} ORDER BY ${def.pk} DESC LIMIT 200`,
      );

      for (let j = 0; j < def.fields.length; j++) {
        const field = def.fields[j];
        if (field.source) {
          field.options = await runDBCommand(
            field.sourceQuery ||
              `SELECT ${field.sourceId} AS id, ${field.sourceLabel} AS label FROM ${field.source} ORDER BY ${field.sourceLabel}`,
          );
        }
      }

      resources.push({
        key: key,
        label: def.label,
        table: def.table,
        pk: def.pk,
        fields: def.fields,
        rows: rows,
      });
    }

    res.render("admin", { resources, stationOptions });
  } catch (e) {
    console.error(e);
    res.status(500).send("Не вдалося завантажити довідники.");
  }
};

// отримати дані з форми та підготувати їх до запису в базу даних
function valuesFrom(body, def) {
  const values = [];

  for (let i = 0; i < def.fields.length; i++) {
    const f = def.fields[i];
    if (f.virtual) {
      continue;
    }

    const value = body[f.name];

    if (f.type === "checkbox") {
      values.push(value === "on" || value === "1" || value === "true" ? 1 : 0);
    } else if (value === undefined || value === "") {
      values.push(null);
    } else if (f.type === "number") {
      const number = Number(value);
      if (!Number.isFinite(number)) {
        throw new Error(`Перевірте поле «${f.label}».`);
      }
      values.push(number);
    } else if (f.type === "datetime-local") {
      values.push(String(value).replace("T", " ") + ":00");
    } else {
      values.push(String(value).trim());
    }
  }

  return values;
}

// Повертає тільки ті поля, які реально відповідають стовпцям таблиці БД
function getDatabaseFields(def) {
  const fields = [];
  for (let i = 0; i < def.fields.length; i++) {
    if (!def.fields[i].virtual) fields.push(def.fields[i]);
  }
  return fields;
}

// Перевіряє, чи всі обов'язкові поля заповнені
function hasMissingRequiredField(fields, values) {
  for (let i = 0; i < fields.length; i++) {
    if (fields[i].required && (values[i] === null || values[i] === ""))
      return true;
  }
  return false;
}

// додавання нового запису в базу даних
exports.create = async function (req, res) {
  try {
    const def = definitions[req.params.resource];
    if (!def) {
      return res.sendStatus(404);
    }

    const dbFields = getDatabaseFields(def);
    const values = valuesFrom(req.body, def);
    if (hasMissingRequiredField(dbFields, values)) {
      return res
        .status(400)
        .json({ message: "Заповніть усі обов’язкові поля." });
    }

    const columns = [];
    for (let i = 0; i < dbFields.length; i++) {
      columns.push(dbFields[i].name);
    }
    const insertValues = values;

    const placeholders = [];
    for (let i = 0; i < columns.length; i++) {
      placeholders.push("?");
    }

    await runDBCommand(
      `INSERT INTO ${def.table}(${columns.join(", ")}) VALUES(${placeholders.join(", ")})`,
      insertValues,
    );

    res.json({ success: true });
  } catch (e) {
    console.error(e);
    res.status(400).json({
      message:
        e.code === "ER_ROW_IS_REFERENCED_2"
          ? "Запис використовується іншими даними."
          : e.message || "Не вдалося створити запис.",
    });
  }
};

// редагування вже наявного запису
exports.update = async function (req, res) {
  try {
    const def = definitions[req.params.resource];
    if (!def) {
      return res.sendStatus(404);
    }

    const id = Number(req.params.id);
    if (!Number.isInteger(id) || id < 1) {
      return res.status(400).json({ message: "Неправильний ідентифікатор." });
    }

    const dbFields = getDatabaseFields(def);
    const values = valuesFrom(req.body, def);
    if (hasMissingRequiredField(dbFields, values)) {
      return res
        .status(400)
        .json({ message: "Заповніть усі обов’язкові поля." });
    }

    const assignments = [];
    for (let i = 0; i < dbFields.length; i++) {
      assignments.push(`${dbFields[i].name} = ?`);
    }
    const updateValues = values;

    updateValues.push(id);
    await runDBCommand(
      `UPDATE ${def.table} SET ${assignments.join(", ")} WHERE ${def.pk} = ?`,
      updateValues,
    );

    res.json({ success: true });
  } catch (e) {
    console.error(e);
    res.status(400).json({
      message: "Не вдалося змінити запис. Перевірте зв’язки та значення полів.",
    });
  }
};

// видалення запису
exports.remove = async function (req, res) {
  try {
    const def = definitions[req.params.resource];
    if (!def) {
      return res.sendStatus(404);
    }

    const id = Number(req.params.id);
    await runDBCommand(`DELETE FROM ${def.table} WHERE ${def.pk} = ?`, [id]);

    res.json({ success: true });
  } catch (e) {
    res.status(400).json({
      message:
        "Запис має пов’язані рейси, вагони, місця або квитки й не може бути видалений.",
    });
  }
};
