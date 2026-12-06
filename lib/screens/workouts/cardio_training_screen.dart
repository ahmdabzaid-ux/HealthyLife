import 'package:flutter/material.dart';

import '../../services/workout_catalog.dart';
import 'workout_ui.dart';

class CardioTrainingScreen extends StatelessWidget {
  const CardioTrainingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final activities = WorkoutCatalog.cardioActivities;

    return Scaffold(
      backgroundColor: WorkoutColors.background,
      appBar: WorkoutPageAppBar(
        title: workoutText(context, 'Cardio Training', 'تمارين الكارديو'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: <Widget>[
          WorkoutImagePlaceholder(
            imageAsset: WorkoutCatalog.cardioImage,
            icon: Icons.directions_run_rounded,
            height: 148,
            borderRadius: 20,
          ),
          const SizedBox(height: 18),
          Text(
            workoutText(context, 'Choose your activity', 'اختر نشاطك'),
            style: const TextStyle(
              color: WorkoutColors.text,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            workoutText(
              context,
              'Cardio session logging needs the account server. The activities below are listed, and logging will work here once the server is connected.',
              'تسجيل جلسات الكارديو محتاج السيرفر. الأنشطة تحت معروضة، والتسجيل هيشتغل هنا لما السيرفر يتوصل.',
            ),
            style: const TextStyle(
              color: WorkoutColors.muted,
              fontSize: 12,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          GridView.builder(
            itemCount: activities.length,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 11,
              mainAxisSpacing: 11,
              childAspectRatio: 1.25,
            ),
            itemBuilder: (context, index) {
              final activity = activities[index];
              return Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => showWorkoutComingSoon(
                    context,
                    'Cardio session logging needs the account server. It will work here once the server is connected.',
                    'تسجيل جلسات الكارديو محتاج السيرفر. هيشتغل هنا لما السيرفر يتوصل.',
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: WorkoutColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: WorkoutColors.paleBlue,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            activity.icon,
                            color: WorkoutColors.primary,
                            size: 23,
                          ),
                        ),
                        const SizedBox(height: 11),
                        Text(
                          cardioActivityTitle(context, activity),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: WorkoutColors.text,
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          cardioActivityDescription(context, activity),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: WorkoutColors.muted,
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
