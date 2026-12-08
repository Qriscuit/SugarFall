package com.sungati.sugarfall.admob;

import android.content.Context;

import com.google.android.libraries.ads.mobile.sdk.MobileAds;
import com.google.android.libraries.ads.mobile.sdk.common.AgeRestrictedTreatment;
import com.google.android.libraries.ads.mobile.sdk.common.RequestConfiguration;
import com.google.android.libraries.ads.mobile.sdk.common.RequestConfiguration.MaxAdContentRating;
import com.google.android.ump.UserMessagingPlatform;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

import java.util.Arrays;

/** Adds the consent and teen-treatment APIs missing from the pinned Poing Android addon. */
public final class SugarfallAdMobPolicy extends GodotPlugin {
    public SugarfallAdMobPolicy(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "SugarfallAdMobPolicy";
    }

    @UsedByGodot
    public boolean can_request_ads() {
        Context context = getContext();
        return context != null && UserMessagingPlatform.getConsentInformation(context).canRequestAds();
    }

    @UsedByGodot
    public boolean configure_teen_requests(String maxContentRating, String[] testDeviceIds) {
        MaxAdContentRating rating;
        switch (maxContentRating) {
            case "G":
                rating = MaxAdContentRating.MAX_AD_CONTENT_RATING_G;
                break;
            case "PG":
                rating = MaxAdContentRating.MAX_AD_CONTENT_RATING_PG;
                break;
            case "T":
                rating = MaxAdContentRating.MAX_AD_CONTENT_RATING_T;
                break;
            case "MA":
                rating = MaxAdContentRating.MAX_AD_CONTENT_RATING_MA;
                break;
            default:
                return false;
        }

        MobileAds.setRequestConfiguration(new RequestConfiguration.Builder()
                .setMaxAdContentRating(rating)
                .setTestDeviceIds(Arrays.asList(testDeviceIds))
                .setAgeRestrictedTreatment(AgeRestrictedTreatment.TEEN)
                .build());
        return has_teen_treatment();
    }

    @UsedByGodot
    public boolean has_teen_treatment() {
        return MobileAds.getRequestConfiguration().getAgeRestrictedTreatment() == AgeRestrictedTreatment.TEEN;
    }
}
