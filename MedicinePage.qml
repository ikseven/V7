import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import DrugManage

MedicineListPage {
    id: root
    objectName: "medicinePage"

    mode: "manage"
    medicineManager: root.medicineManager
    medicineListModel: root.medicineListModel
}
