import com.android.build.gradle.AppExtension

val android = project.extensions.getByType(AppExtension::class.java)

android.apply {
    flavorDimensions("flavor-type")

    productFlavors {
        create("dev") {
            dimension = "flavor-type"
            applicationId = "pe.taxivip.taxivipDriver.dev"
            resValue(type = "string", name = "app_name", value = "TaxiVip Driver Dev")
        }
        create("staging") {
            dimension = "flavor-type"
            applicationId = "pe.taxivip.taxivipDriver.stg"
            resValue(type = "string", name = "app_name", value = "TaxiVip Driver Staging")
        }
        create("prod") {
            dimension = "flavor-type"
            applicationId = "pe.taxivip.taxivipDriver"
            resValue(type = "string", name = "app_name", value = "TaxiVip Driver")
        }
    }

    buildFeatures.resValues = true
}